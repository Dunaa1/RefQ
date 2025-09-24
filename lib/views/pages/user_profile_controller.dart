import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:refq_app/views/pages/user_profile_model.dart';


class UserProfileController extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  UserProfileModel? _userProfile;
  bool _isLoading = false;
  String? _error;

  UserProfileModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Fetch user profile from Firestore
  /*Future<void> fetchUserProfile() async {
    try {
      _setLoading(true);
      _setError(null);

      final user = _auth.currentUser;
      if (user == null) {
        _setError('No authenticated user found');
        return;
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (doc.exists) {
        _userProfile = UserProfileModel.fromFirestore(user.uid, doc.data()!);
      } else {
        // Create default profile if doesn't exist
        _userProfile = UserProfileModel(
          uid: user.uid,
          name: user.displayName ?? 'User',
          phone: user.phoneNumber ?? '',
          photoUrl: user.photoURL,
        );
        await _createUserProfile(_userProfile!);
      }

      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch profile: $e');
    } finally {
      _setLoading(false);
    }
  }
*/
// بحذفة بس للتجربة
  Future<void> fetchUserProfile() async {
    try {
      _setLoading(true);
      _setError(null);

      // 🔹 TEMP: dummy data (skip Firebase)
      _userProfile = UserProfileModel(
        uid: "dummy123",
        name: "Jane Doe",
        phone: "0551234567",
        photoUrl: null, // or provide a test image URL
      );

      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch profile: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Create user profile in Firestore
  Future<void> _createUserProfile(UserProfileModel profile) async {
    await _firestore
        .collection('users')
        .doc(profile.uid)
        .set(profile.toFirestore());
  }

  // Update user profile
  Future<bool> updateProfile({
    String? name,
    File? imageFile,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      if (_userProfile == null) return false;

      String? newPhotoUrl = _userProfile!.photoUrl;

      // Upload new image if provided
      if (imageFile != null) {
        newPhotoUrl = await _uploadProfileImage(imageFile);
      }

      // Create updated profile
      final updatedProfile = _userProfile!.copyWith(
        name: name,
        photoUrl: newPhotoUrl,
      );

      // Update Firestore
      await _firestore
          .collection('users')
          .doc(_userProfile!.uid)
          .update(updatedProfile.toFirestore());



      // Update local state
      _userProfile = updatedProfile;
      notifyListeners();

      return true;
    } catch (e) {
      _setError('Failed to update profile: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Upload profile image to Firebase Storage
  Future<String> _uploadProfileImage(File imageFile) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No authenticated user');

    final ref = _storage
        .ref()
        .child('profile_images')
        .child('${user.uid}.jpg');

    await ref.putFile(imageFile);
    return await ref.getDownloadURL();
  }

  // Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 70,
      );

      if (pickedFile != null) {
        return File(pickedFile.path);
      }
      return null;
    } catch (e) {
      _setError('Failed to pick image: $e');
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      await _auth.signOut();
      _userProfile = null;
      notifyListeners();
    } catch (e) {
      _setError('Failed to sign out: $e');
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    if (error != null) notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
