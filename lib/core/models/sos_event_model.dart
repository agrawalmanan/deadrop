import 'package:cloud_firestore/cloud_firestore.dart';

class SOSEventModel {
  final String eventId;
  final String userId;
  final String status; // ACTIVE, RESOLVED, EXPIRED
  final Timestamp triggeredAt;
  final String triggerMethod; // VOLUME_BUTTON, IN_APP, LOCK_SCREEN
  final bool resolved;
  final Timestamp? resolvedAt;
  final String? audioRecordingUrl;
  final String? audioRecordingId;

  SOSEventModel({
    required this.eventId,
    required this.userId,
    required this.status,
    required this.triggeredAt,
    required this.triggerMethod,
    required this.resolved,
    this.resolvedAt,
    this.audioRecordingUrl,
    this.audioRecordingId,
  });

  factory SOSEventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SOSEventModel(
      eventId: data['eventId'] ?? doc.id,
      userId: data['userId'] ?? '',
      status: data['status'] ?? 'UNKNOWN',
      triggeredAt: data['triggeredAt'] ?? Timestamp.now(),
      triggerMethod: data['triggerMethod'] ?? 'UNKNOWN',
      resolved: data['resolved'] ?? false,
      resolvedAt: data['resolvedAt'] as Timestamp?,
      audioRecordingUrl: data['audioRecordingUrl'],
      audioRecordingId: data['audioRecordingId'],
    );
  }

  bool get isActive => status == 'ACTIVE';
}

class LocationPoint {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double speed;
  final double bearing;
  final double altitude;
  final Timestamp timestamp;
  final int batteryLevel;

  LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.speed,
    required this.bearing,
    required this.altitude,
    required this.timestamp,
    required this.batteryLevel,
  });

  factory LocationPoint.fromMap(Map<String, dynamic> data) {
    return LocationPoint(
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0,
      speed: (data['speed'] as num?)?.toDouble() ?? 0,
      bearing: (data['bearing'] as num?)?.toDouble() ?? 0,
      altitude: (data['altitude'] as num?)?.toDouble() ?? 0,
      timestamp: data['timestamp'] ?? Timestamp.now(),
      batteryLevel: data['batteryLevel'] ?? 0,
    );
  }
}