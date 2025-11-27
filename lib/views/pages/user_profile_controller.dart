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

  // Constant notification radius (in kilometers)
  static const double NOTIFICATION_RADIUS = 10.0;

  Future<void> initializeUser(String userId) async {
    isLoading = true;
    notifyListeners();

    try {
      final doc = await _firestore.collection("users").doc(userId).get();
      if (doc.exists && doc.data() != null) {
        currentUser = UserProfileModel.fromMap(doc.data()!, doc.id);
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

      // Update local model too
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
      String userId,
      double latitude,
      double longitude,
      ) async {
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

  // Enable volunteer mode with location
  Future<bool> enableVolunteerMode(String userId) async {
    try {
      debugPrint('🟢 Enabling volunteer mode...');

      // Check location permissions
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location service not enabled, requesting...');
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          debugPrint('❌ Location service not enabled');
          return false;
        }
      }

      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        debugPrint('Location permission denied, requesting...');
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          debugPrint('❌ Location permission not granted');
          return false;
        }
      }

      debugPrint('✅ Location permissions granted');

      // Get current location
      LocationData locationData = await _location.getLocation();

      if (locationData.latitude == null || locationData.longitude == null) {
        debugPrint('❌ Could not get location');
        return false;
      }

      debugPrint('📍 Got location: ${locationData.latitude}, ${locationData.longitude}');

      // Get FCM token
      String? fcmToken;
      try {
        fcmToken = await FirebaseMessaging.instance.getToken();
        debugPrint('✅ FCM Token: $fcmToken');
      } catch (e) {
        debugPrint('⚠️ Error getting FCM token: $e');
      }

      // Update Firestore with volunteer data
      await _firestore.collection('users').doc(userId).update({
        'is_volunteer': true,
        'latitude': locationData.latitude,
        'longitude': locationData.longitude,
        'location_updated_at': FieldValue.serverTimestamp(),
        'notification_radius': NOTIFICATION_RADIUS,
        'fcmToken': fcmToken,
      });

      debugPrint('✅ Firestore updated with volunteer data');

      // Update local model
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          isVolunteer: true,
          latitude: locationData.latitude,
          longitude: locationData.longitude,
        );
        notifyListeners();
      }

      // ✅ FIXED: Start listening to location updates (no await needed, it's a stream)
      _startLocationUpdates(userId);

      debugPrint('✅ Volunteer mode enabled successfully!');
      debugPrint('   Location: ${locationData.latitude}, ${locationData.longitude}');
      debugPrint('   Notification radius: $NOTIFICATION_RADIUS km');

      return true;
    } catch (e) {
      debugPrint('❌ Error enabling volunteer mode: $e');
      return false;
    }
  }

  // Disable volunteer mode
  Future<void> disableVolunteerMode(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'is_volunteer': false,
        'latitude': FieldValue.delete(),
        'longitude': FieldValue.delete(),
        'location_updated_at': FieldValue.delete(),
        'notification_radius': FieldValue.delete(),
        'fcmToken': FieldValue.delete(),
      });

      if (currentUser != null) {
        currentUser = currentUser!.copyWith(
          isVolunteer: false,
          latitude: null,
          longitude: null,
        );
        notifyListeners();
      }

      debugPrint('Volunteer mode disabled');
    } catch (e) {
      debugPrint('Error disabling volunteer mode: $e');
    }
  }

  // ✅ FIXED: Changed to void (not Future<void>) - this starts a stream listener
  void _startLocationUpdates(String userId) {
    _location.onLocationChanged.listen((LocationData currentLocation) {
      if (currentLocation.latitude != null && currentLocation.longitude != null) {
        _firestore.collection('users').doc(userId).update({
          'latitude': currentLocation.latitude,
          'longitude': currentLocation.longitude,
          'location_updated_at': FieldValue.serverTimestamp(),
        }).then((_) {
          debugPrint('Location updated: ${currentLocation.latitude}, ${currentLocation.longitude}');
        }).catchError((e) {
          debugPrint('Error updating location: $e');
        });

        if (currentUser != null) {
          currentUser = currentUser!.copyWith(
            latitude: currentLocation.latitude,
            longitude: currentLocation.longitude,
          );
          notifyListeners();
        }
      }
    });
  }
  // Upload profile picture
  Future<String?> uploadProfilePicture(String userId, File imageFile) async {
    try {
      // 1. Upload image to Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures/$userId.jpg');

      await storageRef.putFile(imageFile);

      // 2. Get download URL
      final downloadUrl = await storageRef.getDownloadURL();

      // 3. Update user document in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'profile_photo': downloadUrl});

      // 4. Update local model
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(photoUrl: downloadUrl);
        notifyListeners();
      }

      // 5. Return URL
      return downloadUrl;
    } catch (e) {
      debugPrint("Error uploading image: $e");
      return null;
    }
  }
}