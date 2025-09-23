import 'dart:io';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'user_model.dart';

/// Profile provider managing user profile state and Firebase operations
class ProfileProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  // State variables
  UserModel? _userModel;
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  // Getters
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;
  bool get hasUser => _userModel != null;

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  /// Initialize profile and setup real-time listener
  Future<void> initializeProfile() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      _setError('المستخدم غير مسجل دخول');
      return;
    }

    _setLoading(true);
    try {
      await _setupRealtimeListener(currentUser.uid);
      _clearError();
    } catch (e) {
      _setError('خطأ في تحميل الملف الشخصي: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Setup real-time Firestore listener for user profile
  Future<void> _setupRealtimeListener(String uid) async {
    _userSubscription?.cancel();

    _userSubscription = _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (documentSnapshot) async {
        if (documentSnapshot.exists) {
          _userModel = UserModel.fromMap(documentSnapshot.data()!);
        } else {
          // Create default profile if doesn't exist
          await _createDefaultProfile(uid);
        }
        notifyListeners();
      },
      onError: (error) {
        _setError('خطأ في استلام البيانات: $error');
      },
    );
  }

  /// Create default user profile in Firestore
  Future<void> _createDefaultProfile(String uid) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _userModel = UserModel(
      uid: uid,
      name: '',
      phoneNumber: currentUser.phoneNumber ?? '',
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    try {
      await _firestore.collection('users').doc(uid).set(_userModel!.toMap());
    } catch (e) {
      _setError('خطأ في إنشاء الملف الشخصي: $e');
    }
  }

  /// Update user profile name
  Future<bool> updateProfileName(String name) async {
    if (_userModel == null) return false;

    // Validate name
    final validationError = _validateName(name);
    if (validationError != null) {
      _setError(validationError);
      return false;
    }

    _setUpdating(true);
    try {
      final updatedUser = _userModel!.copyWith(
        name: name.trim(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await _firestore
          .collection('users')
          .doc(_userModel!.uid)
          .update(updatedUser.toMap());

      _clearError();
      return true;
    } catch (e) {
      _setError('خطأ في تحديث الاسم: $e');
      return false;
    } finally {
      _setUpdating(false);
    }
  }

  /// Upload profile image and update user profile
  Future<bool> uploadProfileImage() async {
    if (_userModel == null) return false;

    try {
      // Pick image from gallery
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image == null) return false; // User cancelled

      _setUpdating(true);

      // Upload image to Firebase Storage
      final imageUrl = await _uploadImageToStorage(File(image.path));

      if (imageUrl == null) {
        _setError('فشل في رفع الصورة');
        return false;
      }

      // Update profile with new image URL
      final updatedUser = _userModel!.copyWith(
        profileImageUrl: imageUrl,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await _firestore
          .collection('users')
          .doc(_userModel!.uid)
          .update(updatedUser.toMap());

      _clearError();
      return true;
    } catch (e) {
      _setError('خطأ في تحديث الصورة: $e');
      return false;
    } finally {
      _setUpdating(false);
    }
  }

  /// Upload image file to Firebase Storage
  Future<String?> _uploadImageToStorage(File imageFile) async {
    if (_userModel == null) return null;

    try {
      final ref = _storage
          .ref()
          .child('profile_images')
          .child('${_userModel!.uid}.jpg');

      final uploadTask = await ref.putFile(imageFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  /// Sign out user and clear data
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _userSubscription?.cancel();
      _userModel = null;
      _clearError();
      notifyListeners();
    } catch (e) {
      _setError('خطأ في تسجيل الخروج: $e');
    }
  }

  /// Validate name input
  String? _validateName(String name) {
    if (name.trim().isEmpty) {
      return 'الاسم مطلوب';
    }
    if (name.trim().length < 2) {
      return 'الاسم يجب أن يكون حرفين على الأقل';
    }
    return null;
  }

  /// Validate name for form validation
  String? validateName(String? value) {
    if (value == null) return 'الاسم مطلوب';
    return _validateName(value);
  }

  // Helper methods for state management
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setUpdating(bool updating) {
    _isUpdating = updating;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _clearError();
    notifyListeners();
  }
}
