import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:refq_app/views/pages/user_model.dart'; // تأكد أن مسار النموذج صحيح

class ProfileProvider extends ChangeNotifier {
  // Dependencies
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  // Private State
  UserModel? _userModel;
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;
  String? _successMessage; // تمت إضافة متغير لرسائل النجاح
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  // Public Getters
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  bool get hasUser => _userModel != null;

  ProfileProvider() {
    // عند إنشاء الـ Provider، ابدأ مباشرة في تهيئة الملف الشخصي
    initializeProfile();
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  // --- Main Public Methods ---

  /// يبدأ عملية تحميل الملف الشخصي والاستماع للتحديثات الفورية
  Future<void> initializeProfile() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      _setError('المستخدم غير مسجل دخول');
      return;
    }
    await _executeAction(
          () => _setupRealtimeListener(currentUser.uid),
      isUpdate: false, // هذه عملية تحميل وليست تحديث
    );
  }

  /// تحديث اسم المستخدم
  Future<void> updateProfileName(String name) async {
    if (_userModel == null) return;

    // التحقق من صحة الاسم أولاً
    final validationError = _validateName(name);
    if (validationError != null) {
      _setError(validationError);
      return;
    }

    await _executeAction(() async {
      final updatedUser = _userModel!.copyWith(
        name: name.trim(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _firestore.collection('users').doc(_userModel!.uid).update(updatedUser.toMap());
      _setSuccess('تم تحديث الاسم بنجاح!');
    });
  }

  /// رفع وتحديث صورة الملف الشخصي
  Future<void> uploadProfileImage() async {
    if (_userModel == null) return;

    await _executeAction(() async {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );

      if (image == null) return; // المستخدم ألغى الاختيار

      final imageUrl = await _uploadImageToStorage(File(image.path));
      if (imageUrl == null) {
        throw Exception('فشل في رفع الصورة إلى التخزين');
      }

      final updatedUser = _userModel!.copyWith(
        profileImageUrl: imageUrl,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _firestore.collection('users').doc(_userModel!.uid).update(updatedUser.toMap());
      _setSuccess('تم تحديث الصورة بنجاح!');
    });
  }

  /// تسجيل الخروج
  Future<void> signOut() async {
    await _auth.signOut();
    _userSubscription?.cancel();
    _userModel = null;
    notifyListeners();
  }

  /// دالة عامة لمسح الرسائل بعد عرضها
  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// دالة تستخدم في حقل الإدخال للتحقق من الاسم
  String? validateName(String? value) {
    if (value == null) return 'الاسم مطلوب';
    return _validateName(value);
  }

  // --- Private Helper Methods ---

  /// دالة مركزية لتنفيذ العمليات، لتقليل تكرار الكود
  /// تتعامل مع حالات التحميل والنجاح والخطأ تلقائياً
  Future<void> _executeAction(Future<void> Function() action, {bool isUpdate = true}) async {
    _clearMessages();
    isUpdate ? _setUpdating(true) : _setLoading(true);

    try {
      await action();
    } catch (e) {
      _setError('حدث خطأ: ${e.toString()}');
    } finally {
      isUpdate ? _setUpdating(false) : _setLoading(false);
    }
  }

  /// إعداد الاستماع الفوري للتغيرات في ملف المستخدم
  Future<void> _setupRealtimeListener(String uid) async {
    _userSubscription?.cancel();
    _userSubscription = _firestore.collection('users').doc(uid).snapshots().listen(
          (doc) {
        _isLoading = false; // نتوقف عن التحميل بمجرد وصول أول دفعة بيانات
        if (doc.exists && doc.data() != null) {
          _userModel = UserModel.fromMap(doc.data()!);
        } else {
          // إذا لم يكن للمستخدم ملف شخصي، يتم إنشاؤه تلقائياً
          _createDefaultProfile(uid);
        }
        notifyListeners();
      },
      onError: (error) => _setError('خطأ في استلام البيانات: $error'),
    );
  }

  /// إنشاء ملف شخصي افتراضي للمستخدم الجديد
  Future<void> _createDefaultProfile(String uid) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final defaultUser = UserModel(
      uid: uid,
      name: '',
      phoneNumber: currentUser.phoneNumber ?? '',
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    await _firestore.collection('users').doc(uid).set(defaultUser.toMap());
    _userModel = defaultUser; // تحديث النموذج المحلي مباشرة
  }

  /// رفع ملف الصورة إلى Firebase Storage
  Future<String?> _uploadImageToStorage(File imageFile) async {
    final ref = _storage.ref().child('profile_images').child('${_userModel!.uid}.jpg');
    final uploadTask = await ref.putFile(imageFile);
    return await uploadTask.ref.getDownloadURL();
  }

  /// التحقق من قواعد الاسم
  String? _validateName(String name) {
    if (name.trim().isEmpty) return 'الاسم لا يمكن أن يكون فارغاً';
    if (name.trim().length < 2) return 'الاسم يجب أن يكون حرفين على الأقل';
    return null;
  }

  // --- State Setters ---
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
    _successMessage = null; // مسح رسالة النجاح عند حدوث خطأ
    notifyListeners();
  }

  void _setSuccess(String message) {
    _successMessage = message;
    _errorMessage = null; // مسح رسالة الخطأ عند النجاح
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }
}