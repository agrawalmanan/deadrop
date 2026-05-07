import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? profileImageUrl;
  final GeoPoint? currentLocation;
  final Timestamp? lastLocationUpdate;
  final bool isInDanger;
  final String? activeSOSEvent;
  final Timestamp? lastSOSAt;
  final String? fcmToken;
  final Timestamp createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.profileImageUrl,
    this.currentLocation,
    this.lastLocationUpdate,
    this.isInDanger = false,
    this.activeSOSEvent,
    this.lastSOSAt,
    this.fcmToken,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      profileImageUrl: data['profileImageUrl'],
      currentLocation: data['currentLocation'] as GeoPoint?,
      lastLocationUpdate: data['lastLocationUpdate'] as Timestamp?,
      isInDanger: data['isInDanger'] ?? false,
      activeSOSEvent: data['activeSOSEvent'],
      lastSOSAt: data['lastSOSAt'] as Timestamp?,
      fcmToken: data['fcmToken'],
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'profileImageUrl': profileImageUrl,
      'currentLocation': currentLocation,
      'lastLocationUpdate': lastLocationUpdate,
      'isInDanger': isInDanger,
      'activeSOSEvent': activeSOSEvent,
      'lastSOSAt': lastSOSAt,
      'fcmToken': fcmToken,
      'createdAt': createdAt,
    };
  }
}