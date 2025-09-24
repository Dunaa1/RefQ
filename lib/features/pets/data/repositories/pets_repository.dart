import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/pet.dart';

class PetsRepository {
  final _fs = FirebaseFirestore.instance;
  final _st = FirebaseStorage.instance;
  final _auth = FirebaseAuth.instance;

  Future<String> createPet({required Pet pet, File? photo}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final petId = _fs.collection('tmp').doc().id;
    final ref = _fs.collection('users').doc(user.uid).collection('pets').doc(petId);

    String? photoUrl;
    if (photo != null) {
      final storageRef = _st.ref().child('pets/${user.uid}/$petId.jpg');
      final snap = await storageRef.putFile(photo);
      photoUrl = await snap.ref.getDownloadURL();
    }

    final data = pet
        .copyWith(id: petId, ownerUid: user.uid, photoUrl: photoUrl)
        .toJson()
      ..addAll({
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

    await ref.set(data);
    return petId;
  }

  Future<Pet?> getPet(String petId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated');
    final doc = await _fs.collection('users').doc(uid).collection('pets').doc(petId).get();
    if (!doc.exists) return null;
    final map = doc.data()!..addAll({'id': doc.id});
    return Pet.fromJson(map);
  }
}
