import 'dart:convert';
import 'package:http/http.dart' as http;

class OneSignalService {
  
  // Use your real IDs here
  static const String appId = "494548f5-75ae-4a00-99a0-13870e1452f8";
  static const String restKey = "os_v2_app_jfcur5lvvzfabgnacodq4fcs7c4jobpl4jeulne56y6xujs564c6smjea6fqpyjzbqhmgcqxenjd72k5ikyw5u4rs2ra5gzl6dp4l6q";

  static Future<void> sendSOSNotification({
    required String userName,
    required String eventId,
    required List<String> receiverPlayerIds, // List of Admin/Contact IDs
  }) async {
    
    try {
      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Basic $restKey',
        },
        body: jsonEncode({
          'app_id': appId,
          'include_subscription_ids': receiverPlayerIds,
          'headings': {'en': '🚨 EMERGENCY SOS: $userName'},
          'contents': {'en': 'A user has triggered an SOS. Click to track live location.'},
          'data': {
            'type': 'sos_alert',
            'eventId': eventId,
          },
          'priority': 10, // High priority
          'android_accent_color': 'FF0000', // Red color
        }),
      );

      if (response.statusCode == 200) {
        print("SOS Notification Sent Successfully");
      } else {
        print("Failed to send notification: ${response.body}");
      }
    } catch (e) {
      print("Error sending notification: $e");
    }
  }
}