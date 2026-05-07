import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/platform_channel_service.dart';

enum RecordingState { idle, recording, sending, error }

class AudioProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  RecordingState _state = RecordingState.idle;
  DateTime? _recordingStartTime;
  Timer? _durationTimer;
  Duration _recordingDuration = Duration.zero;

  RecordingState get state => _state;
  Duration get recordingDuration => _recordingDuration;
  bool get isRecording => _state == RecordingState.recording;
  String get formattedDuration {
    final hours = _recordingDuration.inHours.toString().padLeft(2, '0');
    final minutes =
        (_recordingDuration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds =
        (_recordingDuration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  AudioProvider() {
    _checkRecordingState();
  }

  Future<void> _checkRecordingState() async {
    final isRec = await PlatformChannelService.isRecording();
    if (isRec) {
      _state = RecordingState.recording;
      _startDurationTimer();
      notifyListeners();
    }
  }

  Future<void> startRecording() async {
    try {
      await PlatformChannelService.startAudioRecording();
      _state = RecordingState.recording;
      _recordingStartTime = DateTime.now();
      _startDurationTimer();
      notifyListeners();
    } catch (e) {
      _state = RecordingState.error;
      notifyListeners();
    }
  }

  Future<void> stopRecordingSafe() async {
    try {
      await PlatformChannelService.stopAudioRecording(keep: false);
      _resetState();
    } catch (e) {
      _state = RecordingState.error;
      notifyListeners();
    }
  }

  Future<void> stopRecordingAndSend() async {
    try {
      _state = RecordingState.sending;
      notifyListeners();
      await PlatformChannelService.stopAudioRecording(keep: true);
      _resetState();
    } catch (e) {
      _state = RecordingState.error;
      notifyListeners();
    }
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_recordingStartTime != null) {
        _recordingDuration = DateTime.now().difference(_recordingStartTime!);
        notifyListeners();
      }
    });
  }

  void _resetState() {
    _state = RecordingState.idle;
    _recordingStartTime = null;
    _recordingDuration = Duration.zero;
    _durationTimer?.cancel();
    notifyListeners();
  }

  Stream<QuerySnapshot> getRecordingHistory() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('audio_recordings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    super.dispose();
  }
}