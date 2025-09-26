import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/pet.dart';

class PetsRepository {
  final FirebaseFirestore _fs;
  final FirebaseStorage _st;
  final FirebaseAuth _auth;

  PetsRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _fs = firestore ?? FirebaseFirestore.instance,
        _st = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<String> createPet({required Pet pet, File? photo}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final petsCol = _fs.collection('users').doc(user.uid).collection('pets');
    final petDoc = petsCol.doc(); // ✅ id من نفس المجموعة الصحيحة
    final petId = petDoc.id;

    String? photoUrl;
    if (photo != null) {
      final ext = _extFromPath(photo.path); // jpg/png
      final storageRef = _st.ref().child('pets/${user.uid}/$petId.$ext');
      final meta = SettableMetadata(contentType: _contentTypeForExt(ext));
      final snap = await storageRef.putFile(photo, meta);
      photoUrl = await snap.ref.getDownloadURL();
    }

    final data = pet
        .copyWith(id: petId, ownerUid: user.uid, photoUrl: photoUrl)
        .toJson()
      ..addAll({
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

    await petDoc.set(data);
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

  Future<void> updatePet(String petId, Map<String, dynamic> patch) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not authenticated');

    patch['updatedAt'] = FieldValue.serverTimestamp();
    await _fs.collection('users').doc(uid).collection('pets').doc(petId).update(patch);
  }

  String _extFromPath(String path) {
    final i = path.lastIndexOf('.');
    final ext = (i >= 0) ? path.substring(i + 1).toLowerCase() : 'jpg';
    if (ext == 'jpeg') return 'jpg';
    if (ext == 'png' || ext == 'jpg') return ext;
    return 'jpg';
  }

  String _contentTypeForExt(String ext) {
    switch (ext) {
      case 'png': return 'image/png';
      case 'jpg': return 'image/jpeg';
      default: return 'image/jpeg';
    }
  }
}
