import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_profile_model.dart';

class UserProfileController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
          profilePhotoBase64: data["profile_photo"] ?? currentUser!.profilePhotoBase64,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating user: $e");
    }
  }

  Future<void> signOut() async {
    // TODO: add your FirebaseAuth signOut logic here if needed
  }
}
