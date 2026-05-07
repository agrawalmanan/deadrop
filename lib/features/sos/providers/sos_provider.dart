import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/platform_channel_service.dart';
import '../../../core/models/sos_event_model.dart';

enum SOSState { idle, triggered, active, resolving }

class SOSProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  SOSState _state = SOSState.idle;
  SOSEventModel? _activeEvent;
  List<LocationPoint> _locationTrail = [];
  StreamSubscription? _sosEventSubscription;
  StreamSubscription? _locationSubscription;
  StreamSubscription? _nativeSOSSubscription;

  SOSState get state => _state;
  SOSEventModel? get activeEvent => _activeEvent;
  List<LocationPoint> get locationTrail => _locationTrail;
  bool get isSOSActive => _state == SOSState.active;

  SOSProvider() {
    _listenToNativeSOSEvents();
    _checkActiveSOSOnInit();
  }

  void _listenToNativeSOSEvents() {
    _nativeSOSSubscription = PlatformChannelService.sosEventStream.listen(
      (event) {
        final type = event['type'] as String?;
        if (type == 'SOS_TRIGGERED') {
          _state = SOSState.active;
          _loadActiveSOSEvent();
          notifyListeners();
        } else if (type == 'SOS_CANCELLED') {
          _state = SOSState.idle;
          _activeEvent = null;
          _locationTrail.clear();
          notifyListeners();
        }
      },
    );
  }

  Future<void> _checkActiveSOSOnInit() async {
    final isActive = await PlatformChannelService.isSOSActive();
    if (isActive) {
      _state = SOSState.active;
      await _loadActiveSOSEvent();
      notifyListeners();
    }
  }

  Future<void> _loadActiveSOSEvent() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final userDoc = await _firestore.collection('users').doc(userId).get();
    final activeEventId = userDoc.data()?['activeSOSEvent'] as String?;

    if (activeEventId != null) {
      // Listen to SOS event updates
      _sosEventSubscription?.cancel();
      _sosEventSubscription = _firestore
          .collection('sos_events')
          .doc(activeEventId)
          .snapshots()
          .listen((snapshot) {
        if (snapshot.exists) {
          _activeEvent = SOSEventModel.fromFirestore(snapshot);
          notifyListeners();
        }
      });

      // Listen to location trail
      _locationSubscription?.cancel();
      _locationSubscription = _firestore
          .collection('sos_events')
          .doc(activeEventId)
          .collection('location_trail')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .snapshots()
          .listen((snapshot) {
        _locationTrail = snapshot.docs
            .map((doc) => LocationPoint.fromMap(doc.data()))
            .toList();
        notifyListeners();
      });
    }
  }

  Future<void> triggerSOS() async {
    _state = SOSState.triggered;
    notifyListeners();

    final success = await PlatformChannelService.triggerSOS();
    if (success) {
      _state = SOSState.active;
      await _loadActiveSOSEvent();
    } else {
      _state = SOSState.idle;
    }
    notifyListeners();
  }

  Future<void> cancelSOS() async {
    _state = SOSState.resolving;
    notifyListeners();

    await PlatformChannelService.cancelSOS();
    _state = SOSState.idle;
    _activeEvent = null;
    _locationTrail.clear();
    _sosEventSubscription?.cancel();
    _locationSubscription?.cancel();
    notifyListeners();
  }

  // Get SOS history
  Stream<List<SOSEventModel>> getSOSHistory() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore
        .collection('sos_events')
        .where('userId', isEqualTo: userId)
        .orderBy('triggeredAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SOSEventModel.fromFirestore(doc))
            .toList());
  }

  @override
  void dispose() {
    _sosEventSubscription?.cancel();
    _locationSubscription?.cancel();
    _nativeSOSSubscription?.cancel();
    super.dispose();
  }
}