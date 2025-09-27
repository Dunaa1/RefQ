import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_profile_model.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';


class UserProfileController extends ChangeNotifier {

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  bool isLoading = false;
  UserProfileModel? currentUser;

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

  Future<String?> uploadProfilePicture(String userId, File imageFile) async {
    try {
      // 1. نرفع الصورة إلى Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures/$userId.jpg');

      await storageRef.putFile(imageFile);

      // 2. نجيب الرابط بعد الرفع
      final downloadUrl = await storageRef.getDownloadURL();

      // 3. نحدث بيانات المستخدم في Firestore بالحقل الصحيح
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'profile_photo': downloadUrl});
      // 4. تحديث الكائن المحلي
      if (currentUser != null) {
        currentUser = currentUser!.copyWith(photoUrl: downloadUrl);
        notifyListeners();
      }
      // 5. نرجع الرابط
      return downloadUrl;
    } catch (e) {
      debugPrint("Error uploading image: $e");
      return null;
    }
  }


}