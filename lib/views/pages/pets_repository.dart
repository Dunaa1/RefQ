import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../features/pets/data/models/pet.dart';

class PetsRepository {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _storage = FirebaseStorage.instance;

  Future<String> createPet({
    required Pet draft,
    File? photo,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final doc = _db.collection('pets').doc();
    String imageUrl = draft.imageUrl;

    if (photo != null) {
      final ext = _ext(photo.path);
      final ref = _storage.ref('pets/${user.uid}/${doc.id}.$ext');
      final meta = SettableMetadata(contentType: ext == 'png' ? 'image/png' : 'image/jpeg');
      final snap = await ref.putFile(photo, meta);
      imageUrl = await snap.ref.getDownloadURL();
    }

    final data = draft
        .copyWith(
      id: doc.id,
      ownerId: user.uid,
      imageUrl: imageUrl,
      isForAdoption: false,
    )
        .toMap();

    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    await doc.set(data);
    return doc.id;
  }

  Stream<List<Pet>> streamUserPets(String ownerId) {
    return _db
        .collection('pets')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Pet.fromMap(d.id, d.data())).toList());
  }

  String _ext(String path) {
    final i = path.lastIndexOf('.');
    if (i < 0) return 'jpg';
    final e = path.substring(i + 1).toLowerCase();
    if (e == 'jpeg') return 'jpg';
    return (e == 'png' || e == 'jpg') ? e : 'jpg';
  }

  Future<void> deletePet(String petId) async {
    try {
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(petId)
          .delete();
    } catch (e) {
      print("Error deleting pet: $e");
      rethrow;
    }
  }

}

