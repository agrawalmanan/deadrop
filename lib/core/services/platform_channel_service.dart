import 'package:flutter/services.dart';
import '../constants/channel_constants.dart';

class PlatformChannelService {
  static const _sosChannel = MethodChannel(ChannelConstants.sosChannel);
  static const _sosEventChannel = EventChannel(ChannelConstants.sosEventChannel);

  // SOS Methods
  static Future<bool> triggerSOS() async {
    try {
      final result = await _sosChannel.invokeMethod<bool>('triggerSOS');
      return result ?? false;
    } on PlatformException catch (e) {
      print('Failed to trigger SOS: ${e.message}');
      return false;
    }
  }

  static Future<bool> cancelSOS() async {
    try {
      final result = await _sosChannel.invokeMethod<bool>('cancelSOS');
      return result ?? false;
    } on PlatformException catch (e) {
      print('Failed to cancel SOS: ${e.message}');
      return false;
    }
  }

  static Future<bool> isSOSActive() async {
    try {
      final result = await _sosChannel.invokeMethod<bool>('isSOSActive');
      return result ?? false;
    } on PlatformException catch (e) {
      print('Failed to check SOS status: ${e.message}');
      return false;
    }
  }

  // Location Methods
  static Future<void> startLocationTracking() async {
    await _sosChannel.invokeMethod('startLocationTracking');
  }

  static Future<void> stopLocationTracking() async {
    await _sosChannel.invokeMethod('stopLocationTracking');
  }

  // Audio Methods
  static Future<void> startAudioRecording() async {
    await _sosChannel.invokeMethod('startAudioRecording');
  }

  static Future<void> stopAudioRecording({bool keep = false}) async {
    await _sosChannel.invokeMethod('stopAudioRecording', {'keep': keep});
  }

  static Future<bool> isRecording() async {
    try {
      final result = await _sosChannel.invokeMethod<bool>('isRecording');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // SOS Event Stream (from native to Flutter)
  static Stream<Map<String, dynamic>> get sosEventStream {
    return _sosEventChannel
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }
}