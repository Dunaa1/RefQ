import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class PetReport {
  final String id;
  final String userId;
  final LatLng location;
  final String description;
  final String imageUrl;
  final DateTime timestamp;
  final String status; // active, rescued, closed

  PetReport({
    required this.id,
    required this.userId,
    required this.location,
    required this.description,
    this.imageUrl = "",
    required this.timestamp,
    this.status = 'active',
  });

  // Convert to Firestore Map
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'description': description,
      'imageUrl': imageUrl,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status,
    };
  }

  // Create from Firestore Document
  factory PetReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PetReport(
      id: doc.id,
      userId: data['userId'] ?? '',
      location: LatLng(
        data['latitude'] ?? 0.0,
        data['longitude'] ?? 0.0,
      ),
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      status: data['status'] ?? 'active',
    );
  }

  // Create from Map (for local use)
  factory PetReport.fromMap(Map<String, dynamic> map, String id) {
    return PetReport(
      id: id,
      userId: map['userId'] ?? '',
      location: LatLng(
        map['latitude'] ?? 0.0,
        map['longitude'] ?? 0.0,
      ),
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      status: map['status'] ?? 'active',
    );
  }

  // Copy with method for updates
  PetReport copyWith({
    String? id,
    String? userId,
    LatLng? position,
    String? description,
    String? imageUrl,
    DateTime? timestamp,
    String? status,
  }) {
    return PetReport(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      location: position ?? this.location,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }
}