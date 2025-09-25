import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:refq_app/views/pages/user_profile_model.dart';


class UserProfileController extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  UserProfileModel? _currentUser;
  bool _isLoading = false;

  UserProfileModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;

  // Initialize user profile from Firebase
  Future<void> initializeUser(String currentUserId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = _auth.currentUser;
      if (user != null) {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          _currentUser = UserProfileModel.fromMap(doc.data()!);
        } else {
          // Create user profile if it doesn't exist
          _currentUser = UserProfileModel(
            uid: user.uid,
            name: user.displayName ?? 'User',
            email: user.email ?? '',
            photoUrl: user.photoURL,
          );
          await _firestore.collection('users').doc(user.uid).set(_currentUser!.toMap());
        }
      }
    } catch (e) {
      print('Error initializing user: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Pick and upload profile picture
  Future<String?> changeProfilePicture() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (image != null && _currentUser != null) {
        _isLoading = true;
        notifyListeners();

        // Upload image to Firebase Storage
        final ref = _storage.ref().child('profile_pictures/${_currentUser!.uid}.jpg');
        await ref.putFile(File(image.path));
        final downloadUrl = await ref.getDownloadURL();

        // Update user profile with new photo URL
        _currentUser = _currentUser!.copyWith(photoUrl: downloadUrl);
        await _firestore.collection('users').doc(_currentUser!.uid).update({
          'photoUrl': downloadUrl,
        });

        _isLoading = false;
        notifyListeners();
        return downloadUrl;
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error changing profile picture: $e');
    }
    return null;
  }

  // Update user profile
  Future<bool> updateProfile({required String name}) async {
    if (_currentUser == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      _currentUser = _currentUser!.copyWith(name: name);

      // Update Firestore
      await _firestore.collection('users').doc(_currentUser!.uid).update({
        'name': name,
      });

      // Update Firebase Auth display name
      await _auth.currentUser?.updateDisplayName(name);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error updating profile: $e');
      return false;
    }
  }

  // Sign out user
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      print('Error signing out: $e');
    }
  }
}
