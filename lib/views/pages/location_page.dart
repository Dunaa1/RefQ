import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';
import 'package:refq_app/views/pages/notification_center.dart';
import 'package:refq_app/views/pages/pet_report.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

class MapPage extends StatefulWidget {
  final String userId;
  final String? highlightReportId;

  const MapPage({
    super.key,
    required this.userId,
    this.highlightReportId,
  });
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  StreamSubscription<QuerySnapshot>? _petReportsSubscription;
  Timer? _cleanupTimer;
  late GoogleMapController mapController;
  Location location = Location();
  LatLng _center = const LatLng(24.7136, 46.6753);
  Set<Marker> _markers = {};
  bool _isLoading = true;
  Set<Circle> _circles = {};
  String? _highlightedReportId;
  MapType _currentMapType = MapType.normal;
  bool _locationLoaded = false;
  BitmapDescriptor? _petMarkerIcon;
  BitmapDescriptor? _rescuedMarkerIcon;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<dynamic> _searchResults = [];
  bool _showSearchResults = false;
  final Set<Polyline> _polylines = {};
  List<LatLng> _routePoints = [];
  bool _isNavigating = false;
  LatLng? _destination;
  String _navigationInfo = '';

  final String _googleApiKey = 'AIzaSyCkffB0cgWBzv3cjq8CyJlEJFIt5EVhCqE';

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _createCustomMarkerIcons();
    _loadPetReports();
    _runAutomaticCleanup();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _runAutomaticCleanup();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check if we need to highlight a specific report
    if (widget.highlightReportId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _highlightAndShowReport(widget.highlightReportId!);
      });
    }
  }
  Future<void> _runAutomaticCleanup() async {
    try {
      final now = Timestamp.now();
      final fourteenDaysAgo = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 14)),
      );
      final twoMinutesAgo = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(hours: 24)), // For testing
      );

      int injuredCount = 0;
      int rescuedCount = 0;

      // Part 1: Injured pets older than 14 days
      final injuredPetsQuery = await FirebaseFirestore.instance
          .collection('pet_reports')
          .where('isActive', isEqualTo: true)
          .where('isRescued', isEqualTo: false)
          .get();

      final WriteBatch injuredBatch = FirebaseFirestore.instance.batch();

      for (var doc in injuredPetsQuery.docs) {
        final data = doc.data();
        final timestamp = data['timestamp'] as Timestamp?;

        if (timestamp != null && timestamp.compareTo(fourteenDaysAgo) <= 0) {
          injuredBatch.update(doc.reference, {
            'isActive': false,
            'removedAt': FieldValue.serverTimestamp(),
            'removalReason': 'auto_cleanup_14_days',
          });
          injuredCount++;
        }
      }

      if (injuredCount > 0) {
        await injuredBatch.commit();
      }

      // Part 2: Rescued pets older than 2 minutes
      final rescuedPetsQuery = await FirebaseFirestore.instance
          .collection('pet_reports')
          .where('isActive', isEqualTo: true)
          .where('isRescued', isEqualTo: true)
          .get();

      final WriteBatch rescuedBatch = FirebaseFirestore.instance.batch();

      for (var doc in rescuedPetsQuery.docs) {
        final data = doc.data();
        final rescuedAt = data['rescuedAt'] as Timestamp?;

        if (rescuedAt != null && rescuedAt.compareTo(twoMinutesAgo) <= 0) {
          rescuedBatch.update(doc.reference, {
            'isActive': false,
            'removedAt': FieldValue.serverTimestamp(),
            'removalReason': 'auto_cleanup_2_minutes_rescued',
          });
          rescuedCount++;
        }
      }

      if (rescuedCount > 0) {
        await rescuedBatch.commit();
      }

      print('🧹 Auto cleanup complete: $injuredCount injured, $rescuedCount rescued');
    } catch (e) {
      print('❌ Error in automatic cleanup: $e');
    }
  }
  Future<void> _highlightAndShowReport(String reportId) async {
    try {
      final reportDoc = await FirebaseFirestore.instance
          .collection('pet_reports')
          .doc(reportId)
          .get();

      // ✅ Case 1: Pet report doesn't exist or was removed
      if (!reportDoc.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This pet report is no longer available. It may have been rescued or removed.',
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      final reportData = reportDoc.data() as Map<String, dynamic>;
      final isActive = reportData['isActive'] ?? true;

      // ✅ Case 2: Pet was marked as inactive (cleaned up)
      if (!isActive) {
        if (mounted) {
          final isRescued = reportData['isRescued'] ?? false;
          final removalReason = reportData['removalReason'] ?? 'unknown';

          String message;
          if (isRescued) {
            message = '✅ Great news! This pet has been rescued and is no longer on the map.';
          } else if (removalReason.contains('14_days')) {
            message = 'This report was automatically removed after 14 days of inactivity.';
          } else {
            message = 'This pet report has been removed from the map.';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    isRescued ? Icons.check_circle : Icons.info_outline,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(message, style: TextStyle(fontSize: 14)),
                  ),
                ],
              ),
              backgroundColor: isRescued ? Colors.green.shade600 : Colors.orange.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      if (!mounted) return;

      final GeoPoint geoPoint = reportData['location'];
      final LatLng position = LatLng(geoPoint.latitude, geoPoint.longitude);

      setState(() {
        _highlightedReportId = reportId;
        // ✅ Larger, more visible circles
        _circles = {
          // Outer circle - extra large
          Circle(
            circleId: CircleId('${reportId}_outer'),
            center: position,
            radius: 150, // Increased from 100
            fillColor: Colors.red.withOpacity(0.15),
            strokeColor: Colors.red,
            strokeWidth: 4,
            consumeTapEvents: true,
            onTap: () {
              _showPetDetailsWithHighlight(reportId, reportData, position);
            },
          ),
          // Middle circle
          Circle(
            circleId: CircleId('${reportId}_middle'),
            center: position,
            radius: 80, // Increased from 50
            fillColor: Colors.red.withOpacity(0.25),
            strokeColor: Colors.red.shade700,
            strokeWidth: 3,
            consumeTapEvents: true,
            onTap: () {
              _showPetDetailsWithHighlight(reportId, reportData, position);
            },
          ),
          // Inner circle
          Circle(
            circleId: CircleId('${reportId}_inner'),
            center: position,
            radius: 30, // Increased from 20
            fillColor: Colors.red.withOpacity(0.4),
            strokeColor: Colors.red.shade900,
            strokeWidth: 4,
            consumeTapEvents: true,
            onTap: () {
              _showPetDetailsWithHighlight(reportId, reportData, position);
            },
          ),
        };
      });

      // ✅ Zoom in more to ensure circles are visible
      await mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: position,
            zoom: 17.0, // Increased from 18.5 for better circle visibility
            tilt: 0, // Changed from 45 for clearer top-down view
          ),
        ),
      );

      // ✅ Enhanced instruction banner
      if (widget.highlightReportId != null) {
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.pets, color: Colors.white, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '🔴 Injured Pet Located!',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• Look for the RED CIRCLES on the map\n'
                          '• Tap anywhere on the circles to view details\n'
                          '• You can also tap the red paw marker',
                      style: TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
                backgroundColor: Colors.red.shade700,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                margin: EdgeInsets.only(
                  bottom: MediaQuery.of(context).size.height - 250,
                  left: 20,
                  right: 20,
                ),
                duration: const Duration(seconds: 6),
                action: SnackBarAction(
                  label: 'GOT IT',
                  textColor: Colors.white,
                  onPressed: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  },
                ),
              ),
            );
          }
        });
      }
    } catch (e) {
      debugPrint('Error highlighting report: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Unable to locate this pet report. Please try again.'),
                ),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
  // New method to show pet details with a clear highlighted banner
  void _showPetDetailsWithHighlight(String reportId, Map<String, dynamic> data, LatLng position) {
    final bool isRescued = data['isRescued'] ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
            border: Border.all(color: Colors.red.shade600, width: 4),
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Highlighted banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.red.shade600, Colors.red.shade400],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.white, size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '📍 You are viewing this injured pet',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                Navigator.pop(context);
                                setState(() {
                                  _circles.clear();
                                  _highlightedReportId = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 50,
                          height: 5,
                          margin: const EdgeInsets.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isRescued
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              Icons.pets,
                              color: isRescued
                                  ? Colors.green.shade400
                                  : Colors.red.shade400,
                              size: 35,
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isRescued
                                      ? 'Rescued Pet Report'
                                      : 'Injured Pet Report',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  isRescued
                                      ? 'This pet has been rescued ✅'
                                      : 'Needs help urgently',
                                  style: TextStyle(
                                    color: isRescued
                                        ? Colors.green.shade700
                                        : Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isRescued
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isRescued ? 'RESCUED' : 'NEEDS HELP',
                              style: TextStyle(
                                color: isRescued
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.network(
                          data['imageUrl'] ??
                              'https://via.placeholder.com/400x200',
                          width: double.infinity,
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 200,
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: Icon(Icons.error, size: 50),
                              ),
                            );
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              height: 200,
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Description',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              data['description'] ?? 'No description provided',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showRescueConfirmation(reportId, !isRescued);
                          },
                          icon: Icon(
                            isRescued ? Icons.cancel : Icons.check_circle,
                            color: Colors.white,
                          ),
                          label: Text(
                            isRescued
                                ? 'Mark as Not Rescued'
                                : 'Mark as Rescued',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isRescued
                                ? Colors.orange.shade400
                                : Colors.green.shade400,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _openInGoogleMaps(position);
                          },
                          icon: const Icon(Icons.navigation, color: Colors.white),
                          label: const Text(
                            'Navigate with Google Maps',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade400,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      // Clear highlight when modal is closed
      if (mounted) {
        setState(() {
          _circles.clear();
          _highlightedReportId = null;
        });
      }
    });
  }
  // NEW: Validate pet image using Cloud Function
  Future<Map<String, dynamic>> _validatePetImage(String imageUrl) async {
    try {
      final HttpsCallable callable = FirebaseFunctions.instance
          .httpsCallable('validatePetImage');

      final result = await callable.call(<String, dynamic>{
        'imageUrl': imageUrl,
      });

      return {
        'valid': result.data['valid'] ?? false,
        'labels': result.data['labels'] ?? [],
        'message': result.data['message'] ?? '',
      };
    } catch (e) {
      print('Error validating image: $e');
      return {
        'valid': false,
        'labels': [],
        'message': 'Error validating image: $e',
      };
    }
  }
  // Load pet reports from Firestore
  // Add this variable at the top of your _MapPageState class

// Replace the entire _loadPetReports method with this:
  Future<void> _loadPetReports() async {
    try {
      // Cancel any existing subscription
      await _petReportsSubscription?.cancel();

      // Set up real-time listener
      _petReportsSubscription = FirebaseFirestore.instance
          .collection('pet_reports')
          .where('isActive', isEqualTo: true)  // ✅ Only active pets
          .snapshots()  // ✅ Real-time updates
          .listen((snapshot) {
        final newMarkers = <Marker>{};

        for (var doc in snapshot.docs) {
          final data = doc.data();
          final GeoPoint geoPoint = data['location'];
          final LatLng position = LatLng(geoPoint.latitude, geoPoint.longitude);
          final bool isRescued = data['isRescued'] ?? false;

          newMarkers.add(
            Marker(
              markerId: MarkerId(doc.id),
              position: position,
              icon: isRescued
                  ? (_rescuedMarkerIcon ?? BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen))
                  : (_petMarkerIcon ?? BitmapDescriptor.defaultMarker),
              infoWindow: InfoWindow(
                title: isRescued ? '✅ Rescued Pet' : '🐾 Injured Pet',
                snippet: data['description'].length > 50
                    ? '${data['description'].substring(0, 50)}...'
                    : data['description'],
              ),
              onTap: () => _showPetDetails(doc.id, data, position),
            ),
          );
        }

        if (mounted) {
          setState(() {
            _markers = newMarkers;
            _isLoading = false;
          });
        }
      }, onError: (error) {
        print('Error loading pet reports: $error');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error loading pet reports: $error')),
          );
        }
      });
    } catch (e) {
      print('Error setting up pet reports listener: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _createCustomMarkerIcons() async {
    _petMarkerIcon = await _createMarkerIcon(Colors.red );
    _rescuedMarkerIcon = await _createMarkerIcon(Colors.green);
  }

  Future<BitmapDescriptor> _createMarkerIcon(MaterialColor color) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const double size = 150.0;

    final Path pointerPath = Path()
      ..moveTo(size / 2, size)
      ..lineTo(size / 2 - 15, size - 25)..lineTo(size / 2 + 15, size - 25)
      ..close();

    final Paint pointerPaint = Paint()
      ..color = color[400]!
      ..style = PaintingStyle.fill;

    canvas.drawPath(pointerPath, pointerPaint);

    final Paint glowPaint = Paint()
      ..color = color[200]!.withOpacity(0.3)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawCircle(const Offset(size / 2, size / 2 - 10), 48, glowPaint);

    final Paint circlePaint = Paint()
      ..color = color[400]!
      ..style = PaintingStyle.fill;

    canvas.drawCircle(const Offset(size / 2, size / 2 - 10), 45, circlePaint);

    final Paint innerCirclePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
        const Offset(size / 2, size / 2 - 10), 38, innerCirclePaint);

    final Paint pawPaint = Paint()
      ..color = color[400]!
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(size / 2, size / 2 - 2),
        width: 26,
        height: 32,
      ),
      pawPaint,
    );

    final List<Offset> toePositions = [
      const Offset(size / 2 - 18, size / 2 - 20),
      const Offset(size / 2 - 6, size / 2 - 26),
      const Offset(size / 2 + 6, size / 2 - 26),
      const Offset(size / 2 + 18, size / 2 - 20),
    ];

    for (var pos in toePositions) {
      canvas.drawCircle(pos, 9, pawPaint);
    }

    final Paint borderPaint = Paint()
      ..color = color[600]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(const Offset(size / 2, size / 2 - 10), 45, borderPaint);

    final img = await pictureRecorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final bytes = data!.buffer.asUint8List();

    return BitmapDescriptor.fromBytes(bytes);
  }

  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled;
      PermissionStatus permissionGranted;

      serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) return;
      }

      permissionGranted = await location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) return;
      }

      LocationData locationData = await location.getLocation();

      if (locationData.latitude != null && locationData.longitude != null) {
        setState(() {
          _center = LatLng(locationData.latitude!, locationData.longitude!);
          _locationLoaded = true;
        });

        if (mapController != null) {
          mapController.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(target: _center, zoom: 17.0),
            ),
          );
        }

        location.onLocationChanged.listen((LocationData currentLocation) {
          if (currentLocation.latitude != null &&
              currentLocation.longitude != null) {
            setState(() {
              _center = LatLng(
                  currentLocation.latitude!, currentLocation.longitude!);
            });
          }
        });
      }
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    _getUserLocation();
  }

  void _onMapTapped(LatLng position) {
    setState(() {
      _showSearchResults = false;
    });
    _showReportDialog(position);
  }

  void _showReportDialog(LatLng position) {
    final TextEditingController descriptionController = TextEditingController();
    String? selectedImagePath;
    bool isUploading = false;
    bool isValidating = false; // NEW: For validation state
    final ImagePicker picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickImage(ImageSource source) async {
              try {
                final XFile? image = await picker.pickImage(
                  source: source,
                  maxWidth: 1800,
                  maxHeight: 1800,
                  imageQuality: 85,
                );
                if (image != null) {
                  setDialogState(() {
                    selectedImagePath = image.path;
                  });
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error picking image: $e')),
                );
              }
            }

            void showImageSourceDialog() {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: const Text('Choose Image Source'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(
                              Icons.camera_alt, color: Colors.blue),
                          title: const Text('Camera'),
                          onTap: () {
                            Navigator.pop(context);
                            pickImage(ImageSource.camera);
                          },
                        ),
                        ListTile(
                          leading: const Icon(
                              Icons.photo_library, color: Colors.green),
                          title: const Text('Gallery'),
                          onTap: () {
                            Navigator.pop(context);
                            pickImage(ImageSource.gallery);
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            }

            Future<void> submitReport() async {
              if (selectedImagePath == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please add an image of the pet'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              if (descriptionController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please add a description')),
                );
                return;
              }

              setDialogState(() {
                isUploading = true;
                isValidating = true;
              });

              try {
                // Upload image first to get URL for validation
                final file = File(selectedImagePath!);
                final String fileName =
                    'injured_pets/${widget.userId}_${DateTime
                    .now()
                    .millisecondsSinceEpoch}.jpg';

                final storageRef = FirebaseStorage.instance.ref().child(
                    fileName);
                final uploadTask = await storageRef.putFile(file);
                final imageUrl = await uploadTask.ref.getDownloadURL();

                // NEW: Validate the image using Cloud Function
                final validationResult = await _validatePetImage(imageUrl);

                setDialogState(() {
                  isValidating = false;
                });

                if (!validationResult['valid']) {
                  // Delete the uploaded image if validation fails
                  await storageRef.delete();

                  setDialogState(() {
                    isUploading = false;
                  });

                  // Show validation error
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: Row(
                          children: [
                            Icon(Icons.warning, color: Colors.orange.shade400,
                                size: 30),
                            const SizedBox(width: 10),
                            const Text('Invalid Pet Image'),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(validationResult['message']),
                            const SizedBox(height: 10),
                            const Text(
                              'Please upload a clear image of an injured pet.',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey),
                            ),
                            if (validationResult['labels'].isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Text('Detected labels:', style: TextStyle(
                                  fontWeight: FontWeight.bold)),
                              Text(
                                validationResult['labels'].join(', '),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ],
                        ),
                        actions: [
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade400,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                                'OK', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      );
                    },
                  );
                  return;
                }

                // If validation passes, save to Firestore
                final report = {
                  'userId': widget.userId,
                  'location': GeoPoint(position.latitude, position.longitude),
                  'description': descriptionController.text,
                  'imageUrl': imageUrl,
                  'timestamp': FieldValue.serverTimestamp(),
                  'isActive': true,
                  'isRescued': false,
                  'rescuedBy': null,
                  'rescuedAt': null,
                  'validationLabels': validationResult['labels'],
                  // Store validation info
                };
                await FirebaseFirestore.instance.collection('pet_reports').add(report);
                await _loadPetReports();

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('✅ Pet report added successfully!'),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              } catch (e) {
                print('Error submitting report: $e');
                setDialogState(() {
                  isUploading = false;
                  isValidating = false;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error submitting report: $e')),
                );
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.pets,
                              color: Colors.red.shade400,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 15),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Report Injured Pet',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Help save a life',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: isUploading ? null : showImageSourceDialog,
                        child: Container(
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: selectedImagePath == null
                                  ? Colors.red.shade300
                                  : Colors.grey.shade300,
                              width: 2,
                            ),
                          ),
                          child: selectedImagePath == null
                              ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                size: 50,
                                color: Colors.red.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Tap to add photo *',
                                style: TextStyle(
                                  color: Colors.red.shade600,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Camera or Gallery (Required)',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                              : Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.file(
                                  File(selectedImagePath!),
                                  width: double.infinity,
                                  height: 150,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              if (!isUploading)
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: Colors.white,
                                        radius: 18,
                                        child: IconButton(
                                          icon: Icon(
                                            Icons.edit,
                                            size: 18,
                                            color: Colors.grey.shade700,
                                          ),
                                          padding: EdgeInsets.zero,
                                          onPressed: showImageSourceDialog,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      CircleAvatar(
                                        backgroundColor: Colors.red,
                                        radius: 18,
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.delete,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          padding: EdgeInsets.zero,
                                          onPressed: () {
                                            setDialogState(() {
                                              selectedImagePath = null;
                                            });
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        enabled: !isUploading,
                        decoration: InputDecoration(
                          hintText: 'Describe the pet and its condition...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide(
                              color: Colors.red.shade400,
                              width: 2,
                            ),
                          ),
                          prefixIcon: Icon(
                            Icons.description,
                            color: Colors.red.shade400,
                          ),
                        ),
                      ),
                      // NEW: Validation status indicator
                      if (isValidating)
                        Container(
                          margin: const EdgeInsets.only(top: 15),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.blue.shade400),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Validating image with AI...',
                                style: TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isUploading
                                  ? null
                                  : () {
                                Navigator.pop(context);
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isUploading ? null : submitReport,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade400,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: isUploading
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text(
                                'Report',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateRescueStatus(String reportId, bool isRescued) async {
    try {
      await FirebaseFirestore.instance
          .collection('pet_reports')
          .doc(reportId)
          .update({
        'isRescued': isRescued,
        'rescuedBy': isRescued ? widget.userId : null,
        'rescuedAt': isRescued ? FieldValue.serverTimestamp() : null,
      });

      await _loadPetReports();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isRescued
                  ? '✅ Pet marked as rescued!'
                  : 'Pet marked as not rescued',
            ),
            backgroundColor: isRescued ? Colors.green : Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      print('Error updating rescue status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating status: $e')),
        );
      }
    }
  }

  void _showPetDetails(String reportId, Map<String, dynamic> data,
      LatLng position) {
    final bool isRescued = data['isRescued'] ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isRescued
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            Icons.pets,
                            color: isRescued
                                ? Colors.green.shade400
                                : Colors.red.shade400,
                            size: 35,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isRescued
                                    ? 'Rescued Pet Report'
                                    : 'Injured Pet Report',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                isRescued
                                    ? 'This pet has been rescued ✅'
                                    : 'Needs help urgently',
                                style: TextStyle(
                                  color: isRescued
                                      ? Colors.green.shade700
                                      : Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isRescued
                                ? Colors.green.shade100
                                : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isRescued ? 'RESCUED' : 'NEEDS HELP',
                            style: TextStyle(
                              color: isRescued
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.network(
                        data['imageUrl'] ??
                            'https://via.placeholder.com/400x200',
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 200,
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: Icon(Icons.error, size: 50),
                            ),
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 200,
                            color: Colors.grey.shade200,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Description',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            data['description'] ?? 'No description provided',
                            style: const TextStyle(fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showRescueConfirmation(reportId, !isRescued);
                        },
                        icon: Icon(
                          isRescued ? Icons.cancel : Icons.check_circle,
                          color: Colors.white,
                        ),
                        label: Text(
                          isRescued
                              ? 'Mark as Not Rescued'
                              : 'Mark as Rescued',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isRescued
                              ? Colors.orange.shade400
                              : Colors.green.shade400,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _openInGoogleMaps(position);
                        },
                        icon: const Icon(Icons.navigation, color: Colors.white),
                        label: const Text(
                          'Navigate with Google Maps',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade400,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showRescueConfirmation(String reportId, bool newStatus) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(
                  newStatus ? Icons.check_circle : Icons.cancel,
                  color: newStatus ? Colors.green : Colors.orange,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    newStatus ? 'Confirm Rescue' : 'Undo Rescue Status',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            content: Text(
              newStatus
                  ? 'Are you sure this pet has been rescued and is safe?'
                  : 'Are you sure you want to mark this pet as not rescued?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _updateRescueStatus(reportId, newStatus);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: newStatus ? Colors.green : Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  newStatus ? 'Yes, Rescued' : 'Yes, Undo',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _openInGoogleMaps(LatLng destination) async {
    final String googleMapsUrl =
        'https://www.google.com/maps/dir/?api=1&origin=${_center
        .latitude},${_center.longitude}&destination=${destination
        .latitude},${destination.longitude}&travelmode=driving';

    final Uri url = Uri.parse(googleMapsUrl);

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps')),
      );
    }
  }

  Future<void> _searchPlaces(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _showSearchResults = false;
      });
      return;
    }

    final String url =
        'https://maps.googleapis.com/maps/api/place/textsearch/json?query=$query&key=$_googleApiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _searchResults = data['results'] ?? [];
          _showSearchResults = _searchResults.isNotEmpty;
        });
      }
    } catch (e) {
      print('Error searching places: $e');
    }
  }

  void _selectPlace(dynamic place) {
    final lat = place['geometry']['location']['lat'];
    final lng = place['geometry']['location']['lng'];
    final LatLng position = LatLng(lat, lng);

    setState(() {
      _showSearchResults = false;
      _searchController.text = place['name'];
    });

    mapController.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: position, zoom: 16.0),
      ),
    );
  }

  void _goToMyLocation() {
    mapController.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: _center, zoom: 15.0),
      ),
    );
  }

  void _changeMapType() {
    setState(() {
      _currentMapType =
      _currentMapType == MapType.normal ? MapType.satellite : MapType.normal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: CameraPosition(
              target: _center,
              zoom: 12.0,
            ),
            markers: _markers,
            circles: _circles,
            polylines: _polylines,
            onTap: _onMapTapped,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            mapType: _currentMapType,
            zoomControlsEnabled: false,
            compassEnabled: true,
            trafficEnabled: false,
            buildingsEnabled: true,
          ),
          Positioned(
            top: MediaQuery
                .of(context)
                .padding
                .top + 10,
            left: 15,
            right: 15,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () {},
                    color: Colors.grey.shade700,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search location...',
                        hintStyle: TextStyle(color: Colors.grey.shade400),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 15),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _isSearching = value.isNotEmpty;
                        });
                        Future.delayed(const Duration(milliseconds: 500), () {
                          if (value == _searchController.text) {
                            _searchPlaces(value);
                          }
                        });
                      },
                    ),
                  ),
                  if (_isSearching)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _isSearching = false;
                          _showSearchResults = false;
                        });
                      },
                    ),
                  Container(
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        if (_searchController.text.isNotEmpty) {
                          _searchPlaces(_searchController.text);
                        }
                      },
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showSearchResults)
            Positioned(
              top: MediaQuery
                  .of(context)
                  .padding
                  .top + 70,
              left: 15,
              right: 15,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _searchResults.length,
                  itemBuilder: (context, index) {
                    final place = _searchResults[index];
                    return ListTile(
                      leading: const Icon(Icons.location_on, color: Colors.red),
                      title: Text(place['name']),
                      subtitle: Text(
                        place['formatted_address'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _selectPlace(place),
                    );
                  },
                ),
              ),
            ),
          Positioned(
            top: MediaQuery
                .of(context)
                .padding
                .top + 80,
            right: 15,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.white,
              onPressed: _changeMapType,
              child: Icon(
                _currentMapType == MapType.normal ? Icons.layers : Icons.map,
                color: Colors.black87,
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            right: 15,
            child: FloatingActionButton(
              backgroundColor: Colors.white,
              onPressed: _goToMyLocation,
              child: const Icon(
                Icons.my_location,
                color: Colors.blue,
              ),
            ),
          ),
          Positioned(
            bottom: 180,
            right: 15,
            child: Column(
              children: [
                FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.white,
                  onPressed: () {
                    mapController.animateCamera(CameraUpdate.zoomIn());
                  },
                  child: const Icon(Icons.add, color: Colors.black87),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.white,
                  onPressed: () {
                    mapController.animateCamera(CameraUpdate.zoomOut());
                  },
                  child: const Icon(Icons.remove, color: Colors.black87),
                ),
              ],
            ),
          ),

          if (_markers.isEmpty && !_isLoading)
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.touch_app, color: Colors.white, size: 20),
                      SizedBox(width: 10),
                      Text(
                        'Tap on map to report injured pet',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.userId,
        currentPage: NavBarPage.location,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _petReportsSubscription?.cancel();
    super.dispose();
  }
}