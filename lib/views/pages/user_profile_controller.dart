import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_profile_model.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:location/location.dart';

class UserProfileController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Location _location = Location();

  bool isLoading = false;
  UserProfileModel? currentUser;

  // Add subscription to manage location updates
  StreamSubscription<LocationData>? _locationSubscription;
  bool _isTrackingLocation = false;

  static const double NOTIFICATION_RADIUS = 10.0;

  @override
  void dispose() {
    _stopLocationUpdates();
    super.dispose();
  }

  Future<void> initializeUser(String userId) async {
    isLoading = true;
    notifyListeners();
    try {
      final doc = await _firestore.collection("users").doc(userId).get();
      if (doc.exists && doc.data() != null) {
        currentUser = UserProfileModel.fromMap(doc.data()!, doc.id);

        // If user is already a volunteer, restart location tracking
        if (currentUser?.isVolunteer == true) {
          await _startLocationUpdates(userId);
        }
      }
    } catch (e) {
      debugPrint("Error fetching user: $e");
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection("users").doc(userId).update(data);
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          name: data["name"] ?? currentUser!.name,
          photoUrl: data["profile_photo"] ?? currentUser!.photoUrl,
          isVolunteer: data["is_volunteer"] ?? currentUser!.isVolunteer,
          isPetSitter: data["is_pet_sitter"] ?? currentUser!.isPetSitter,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating user: $e");
    }
  }

  Future<void> updateVolunteerLocation(
      String userId, double latitude, double longitude) async {
    try {
      await _firestore.collection("users").doc(userId).update({
        'latitude': latitude,
        'longitude': longitude,
        'location_updated_at': FieldValue.serverTimestamp(),
      });
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          latitude: latitude,
          longitude: longitude,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating location: $e");
    }
  }

  /// Enhanced consent dialog before enabling volunteer mode
  Future<bool> showLocationConsentDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.volunteer_activism,
                  color: Colors.blue.shade700,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Become a Volunteer",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Help save injured pets in your area!",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                _buildFeatureItem(
                  Icons.location_on,
                  "Location Tracking",
                  "We'll monitor your location to match you with nearby pets in need",
                  Colors.blue,
                ),
                const SizedBox(height: 12),
                _buildFeatureItem(
                  Icons.notifications_active,
                  "Instant Alerts",
                  "Receive notifications when injured pets are reported within ${NOTIFICATION_RADIUS.toStringAsFixed(0)}km",
                  Colors.orange,
                ),
                const SizedBox(height: 12),
                _buildFeatureItem(
                  Icons.pets,
                  "Make a Difference",
                  "Be a hero by providing immediate care to animals in distress",
                  Colors.green,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.amber.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "You can disable volunteer mode anytime from your profile settings",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                "Not Now",
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: const Text(
                "Enable Volunteer Mode",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    ) ??
        false;
  }

  Widget _buildFeatureItem(
      IconData icon, String title, String description, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Enable volunteer mode with optimized location handling
  Future<bool> enableVolunteerMode(String userId) async {
    try {
      debugPrint("🔄 Starting volunteer mode enablement...");

      // Step 1: Configure location settings FIRST (before checking service)
      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 10000,
        distanceFilter: 10,
      );
      debugPrint("✅ Location settings configured");

      // Step 2: Check if location service is enabled
      bool serviceEnabled = await _location.serviceEnabled();
      debugPrint("📍 Location service enabled: $serviceEnabled");

      if (!serviceEnabled) {
        debugPrint("⚠️ Requesting location service...");
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          debugPrint("❌ Location service not enabled by user");
          return false;
        }
        debugPrint("✅ Location service enabled");
      }

      // Step 3: Check location permission
      PermissionStatus permissionGranted = await _location.hasPermission();
      debugPrint("🔐 Current permission status: $permissionGranted");

      if (permissionGranted == PermissionStatus.denied) {
        debugPrint("⚠️ Requesting location permission...");
        permissionGranted = await _location.requestPermission();
        debugPrint("🔐 Permission after request: $permissionGranted");

        if (permissionGranted != PermissionStatus.granted &&
            permissionGranted != PermissionStatus.grantedLimited) {
          debugPrint("❌ Location permission not granted");
          return false;
        }
        debugPrint("✅ Location permission granted");
      }

      // Step 4: Get current location with timeout and retry logic
      debugPrint("📍 Attempting to get current location...");
      LocationData? locationData;

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          debugPrint("📍 Location attempt ${attempt + 1}/3");

          locationData = await _location.getLocation().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              debugPrint("⏱️ Location request timed out (attempt ${attempt + 1})");
              throw TimeoutException('Location request timed out');
            },
          );

          if (locationData.latitude != null && locationData.longitude != null) {
            debugPrint("✅ Got location: ${locationData.latitude}, ${locationData.longitude}");
            break; // Success, exit retry loop
          }
        } catch (e) {
          debugPrint("⚠️ Error getting location (attempt ${attempt + 1}): $e");
          if (attempt == 2) {
            // Last attempt failed
            debugPrint("❌ Failed to get location after 3 attempts");
            return false;
          }
          // Wait before retry
          await Future.delayed(const Duration(seconds: 1));
        }
      }

      if (locationData == null ||
          locationData.latitude == null ||
          locationData.longitude == null) {
        debugPrint("❌ Could not get valid location data");
        return false;
      }

      // Step 5: Get FCM token (non-blocking)
      String? fcmToken;
      try {
        fcmToken = await FirebaseMessaging.instance.getToken();
        debugPrint("🔔 FCM Token obtained: ${fcmToken != null}");
      } catch (e) {
        debugPrint("⚠️ Error getting FCM token (non-critical): $e");
      }

      // Step 6: Update Firestore with volunteer status and location
      debugPrint("💾 Updating Firestore...");
      await _firestore.collection('users').doc(userId).update({
        'is_volunteer': true,
        'latitude': locationData.latitude,
        'longitude': locationData.longitude,
        'location_updated_at': FieldValue.serverTimestamp(),
        'notification_radius': NOTIFICATION_RADIUS,
        if (fcmToken != null) 'fcmToken': fcmToken,
      }).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint("⏱️ Firestore update timed out");
          throw TimeoutException('Firestore update timed out');
        },
      );
      debugPrint("✅ Firestore updated successfully");

      // Step 7: Update local user model
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          isVolunteer: true,
          latitude: locationData.latitude,
          longitude: locationData.longitude,
        );
        notifyListeners();
        debugPrint("✅ Local user model updated");
      }

      // Step 8: Start location tracking
      await _startLocationUpdates(userId);

      debugPrint("🎉 Volunteer mode enabled successfully");
      return true;

    } catch (e, stackTrace) {
      debugPrint("❌ Error enabling volunteer mode: $e");
      debugPrint("Stack trace: $stackTrace");
      return false;
    }
  }

  Future<void> _startLocationUpdates(String userId) async {
    // Prevent multiple subscriptions
    if (_isTrackingLocation) {
      debugPrint("⚠️ Location tracking already active");
      return;
    }

    // Cancel any existing subscription first
    _stopLocationUpdates();

    debugPrint("🚀 Starting location tracking...");

    try {
      // Configure location settings
      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 10000, // Update every 10 seconds
        distanceFilter: 10, // Update when moved 10 meters
      );

      _isTrackingLocation = true;

      // Start listening to location changes
      _locationSubscription = _location.onLocationChanged.listen(
            (LocationData currentLocation) {
          if (currentLocation.latitude != null &&
              currentLocation.longitude != null) {

            debugPrint("📍 Location updated: ${currentLocation.latitude}, ${currentLocation.longitude}");

            // Update Firestore (non-blocking)
            _firestore.collection('users').doc(userId).update({
              'latitude': currentLocation.latitude,
              'longitude': currentLocation.longitude,
              'location_updated_at': FieldValue.serverTimestamp(),
            }).then((_) {
              debugPrint("✅ Location saved to Firestore");
            }).catchError((error) {
              debugPrint("❌ Error updating location in Firestore: $error");
            });

            // Update local model
            if (currentUser != null) {
              currentUser = currentUser!.copyWith(
                latitude: currentLocation.latitude,
                longitude: currentLocation.longitude,
              );
              notifyListeners();
            }
          }
        },
        onError: (error) {
          debugPrint("❌ Error in location stream: $error");
        },
        cancelOnError: false, // Keep listening even if there's an error
      );

      debugPrint("✅ Location tracking started for user: $userId");

    } catch (e) {
      debugPrint("❌ Error starting location tracking: $e");
      _isTrackingLocation = false;
    }
  }

  void _stopLocationUpdates() {
    if (_locationSubscription != null) {
      _locationSubscription?.cancel();
      _locationSubscription = null;
      _isTrackingLocation = false;
      debugPrint("🛑 Location tracking stopped");
    }
  }

  Future<void> disableVolunteerMode(String userId) async {
    try {
      debugPrint("🔄 Disabling volunteer mode...");

      // Stop location tracking first
      _stopLocationUpdates();

      // Update Firestore
      await _firestore.collection('users').doc(userId).update({
        'is_volunteer': false,
        'latitude': FieldValue.delete(),
        'longitude': FieldValue.delete(),
        'location_updated_at': FieldValue.delete(),
        'notification_radius': FieldValue.delete(),
        'fcmToken': FieldValue.delete(),
      });

      // Update local model
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          isVolunteer: false,
          latitude: null,
          longitude: null,
        );
        notifyListeners();
      }

      debugPrint("✅ Volunteer mode disabled successfully");
    } catch (e) {
      debugPrint("❌ Error disabling volunteer mode: $e");
    }
  }

  Future<String?> uploadProfilePicture(String userId, File imageFile) async {
    try {
      final storageRef =
      FirebaseStorage.instance.ref().child('profile_pictures/$userId.jpg');
      await storageRef.putFile(imageFile);
      final downloadUrl = await storageRef.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'profile_photo': downloadUrl});
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(photoUrl: downloadUrl);
        notifyListeners();
      }
      return downloadUrl;
    } catch (e) {
      debugPrint("Error uploading image: $e");
      return null;
    }
  }
}