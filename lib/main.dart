import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
import 'dart:io';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import 'contacts_screen.dart';
import 'features/safe_route/safe_route_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  OneSignal.initialize("494548f5-75ae-4a00-99a0-13870e1452f8");

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const DeadropApp());
}

class DeadropApp extends StatelessWidget {
  const DeadropApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF0A0A0A),
              body: Center(
                child: CircularProgressIndicator(color: Colors.red),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const LoginScreen();
          }
          return const DeadropHome();
        },
      ),
    );
  }
}

class DeadropHome extends StatefulWidget {
  const DeadropHome({super.key});

  @override
  State<DeadropHome> createState() => _DeadropHomeState();
}

class _DeadropHomeState extends State<DeadropHome>
    with SingleTickerProviderStateMixin {
  static const platform = MethodChannel('com.deadrop.app/sos');

  String status = 'Protected';
  bool sosActive = false;
  String locationText = '';
  String? currentSOSDocId;

  final AudioRecorder _recorder = AudioRecorder();
  bool isRecording = false;
  String? recordingPath;
  String recordingStatus = '';

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    platform.setMethodCallHandler((call) async {
      if (call.method == 'volumeSOS') {
        if (!sosActive) {
          triggerSOS(triggerMethod: 'VOLUME_BUTTON');
        }
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _recorder.dispose();
    super.dispose();
  }

  String get userName {
    final user = FirebaseAuth.instance.currentUser;
    return user?.displayName ?? user?.email?.split('@').first ?? 'User';
  }

  // ========== AUDIO RECORDING ==========

  Future<void> startRecording() async {
    try {
      if (await _recorder.hasPermission()) {
        final directory = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        recordingPath = '${directory.path}/recording_$timestamp.m4a';

        await _recorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: recordingPath!,
        );

        setState(() {
          isRecording = true;
          recordingStatus = '🎙️ Recording...';
        });
      } else {
        setState(() {
          recordingStatus = 'Microphone permission denied';
        });
      }
    } catch (e) {
      setState(() {
        recordingStatus = 'Error: $e';
      });
    }
  }

  Future<void> stopRecordingSafe() async {
    try {
      await _recorder.stop();

      if (recordingPath != null) {
        final file = File(recordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }

      setState(() {
        isRecording = false;
        recordingPath = null;
        recordingStatus = 'Recording deleted (safe) ✅';
      });

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            recordingStatus = '';
          });
        }
      });
    } catch (e) {
      setState(() {
        recordingStatus = 'Error: $e';
      });
    }
  }

  Future<String?> stopRecordingAndUpload() async {
    try {
      await _recorder.stop();

      setState(() {
        isRecording = false;
        recordingStatus = 'Uploading recording...';
      });

      if (recordingPath == null) return null;

      final file = File(recordingPath!);
      if (!await file.exists()) return null;

      final fileSize = await file.length();
      if (fileSize == 0) return null;

      final cloudinary = CloudinaryPublic(
        'dk5ucqaxu',
        'deadrop_audio',
        cache: false,
      );

      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          recordingPath!,
          resourceType: CloudinaryResourceType.Video,
          folder: 'deadrop/recordings',
        ),
      );

      final audioUrl = response.secureUrl;
      await file.delete();

      setState(() {
        recordingStatus = 'Recording uploaded ✅';
      });

      return audioUrl;
    } catch (e) {
      setState(() {
        recordingStatus = 'Upload error: $e';
      });
      return null;
    }
  }

  // ========== LOCATION ==========

  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // ========== SOS ==========

  Future<void> triggerSOS({String triggerMethod = 'IN_APP_BUTTON'}) async {
    setState(() {
      status = 'Getting location...';
      sosActive = true;
    });

    try {
      String? audioUrl;
      if (isRecording) {
        audioUrl = await stopRecordingAndUpload();
      }

      final position = await getCurrentLocation();

      setState(() {
        status = 'Sending SOS...';
      });

      final docRef =
          await FirebaseFirestore.instance.collection('sos_events').add({
        'status': 'ACTIVE',
        'triggeredAt': FieldValue.serverTimestamp(),
        'triggerMethod': triggerMethod,
        'latitude': position?.latitude,
        'longitude': position?.longitude,
        'accuracy': position?.accuracy,
        'audioRecordingUrl': audioUrl,
        'userName': userName,
      });

      currentSOSDocId = docRef.id;

      final adminDoc = await FirebaseFirestore.instance
          .collection('admins')
          .doc('test_admin')
          .get();

      final adminSubscriptionId = adminDoc.data()?['subscriptionId'];

      if (adminSubscriptionId != null) {
        String locationInfo = '';
        if (position != null) {
          locationInfo =
              '\nLocation: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        }

        await sendPushNotification(
          subscriptionId: adminSubscriptionId,
          title: '🚨 SOS ALERT',
          message: '$userName needs help! $triggerMethod$locationInfo',
        );
      }

      setState(() {
        status = '🚨 SOS ACTIVE';
        if (position != null) {
          locationText = 'Lat: ${position.latitude.toStringAsFixed(6)}\n'
              'Lng: ${position.longitude.toStringAsFixed(6)}\n'
              'Accuracy: ${position.accuracy.toStringAsFixed(1)}m';
        }
      });

      await sendEmergencySMS(
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      startLocationUpdates();
    } catch (e) {
      setState(() {
        status = 'Error: $e';
        sosActive = false;
      });
    }
  }

  void startLocationUpdates() {
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      if (!sosActive) return;

      if (currentSOSDocId != null) {
        FirebaseFirestore.instance
            .collection('sos_events')
            .doc(currentSOSDocId)
            .collection('location_trail')
            .add({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'speed': position.speed,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      setState(() {
        locationText = 'Lat: ${position.latitude.toStringAsFixed(6)}\n'
            'Lng: ${position.longitude.toStringAsFixed(6)}\n'
            'Speed: ${position.speed.toStringAsFixed(1)} m/s';
      });
    });
  }

  Future<void> sendPushNotification({
    required String subscriptionId,
    required String title,
    required String message,
  }) async {
    const String oneSignalAppId = '494548f5-75ae-4a00-99a0-13870e1452f8';
    const String oneSignalRestKey =
        'os_v2_app_jfcur5lvvzfabgnacodq4fcs7c4jobpl4jeulne56y6xujs564c6smjea6fqpyjzbqhmgcqxenjd72k5ikyw5u4rs2ra5gzl6dp4l6q';

    try {
      await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Basic $oneSignalRestKey',
        },
        body: jsonEncode({
          'app_id': oneSignalAppId,
          'include_subscription_ids': [subscriptionId],
          'headings': {'en': title},
          'contents': {'en': message},
          'priority': 10,
        }),
      );
    } catch (e) {
      debugPrint('Push notification error: $e');
    }
  }

  Future<void> sendEmergencySMS({
    required double? latitude,
    required double? longitude,
  }) async {
    final smsPermission = await Permission.sms.request();
    if (!smsPermission.isGranted) return;

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final contactsSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('emergency_contacts')
        .get();

    if (contactsSnapshot.docs.isEmpty) return;

    String locationText = '';
    if (latitude != null && longitude != null) {
      locationText =
          ' Live Location: https://maps.google.com/?q=$latitude,$longitude';
    }

    final message =
        '🚨 EMERGENCY SOS! '
        '$userName needs help! '
        '$locationText '
        'Please call them immediately.';

    for (final doc in contactsSnapshot.docs) {
      final data = doc.data();
      final phone = data['phone'] as String?;

      if (phone != null && phone.isNotEmpty) {
        try {
          await platform.invokeMethod('sendSMS', {
            'phone': phone,
            'message': message,
          });
        } catch (e) {
          debugPrint('SMS error: $e');
        }
      }
    }
  }

  Future<void> cancelSOS() async {
    if (currentSOSDocId != null) {
      await FirebaseFirestore.instance
          .collection('sos_events')
          .doc(currentSOSDocId)
          .update({
        'status': 'RESOLVED',
        'resolvedAt': FieldValue.serverTimestamp(),
      });
    }

    setState(() {
      status = 'Protected';
      sosActive = false;
      locationText = '';
      currentSOSDocId = null;
    });
  }

  // ========== UI ==========

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: sosActive
                ? [
                    const Color(0xFF1A0000),
                    const Color(0xFF0A0A0A),
                  ]
                : [
                    const Color(0xFF0A0A0A),
                    const Color(0xFF0D0D0D),
                  ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ========== APP BAR ==========
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            Colors.red.shade700,
                            Colors.red.shade900,
                          ],
                        ),
                      ),
                      child: const Icon(Icons.shield, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DEADROP',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 4,
                          ),
                        ),
                        Text(
                          'Hello, $userName',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.contacts, color: Colors.grey),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ContactsScreen(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.grey),
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                      },
                    ),
                  ],
                ),
              ),

              // ========== STATUS CARD ==========
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151515),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sosActive
                          ? Colors.red.withOpacity(0.4)
                          : Colors.green.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: sosActive
                              ? Colors.red.withOpacity(0.2)
                              : Colors.green.withOpacity(0.2),
                        ),
                        child: Icon(
                          sosActive ? Icons.warning : Icons.shield,
                          color: sosActive ? Colors.red : Colors.green,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: sosActive ? Colors.red : Colors.green,
                            ),
                          ),
                          Text(
                            sosActive
                                ? 'Emergency services alerted'
                                : 'All systems active',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      if (isRecording) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.mic, color: Colors.red, size: 12),
                              SizedBox(width: 4),
                              Text(
                                'REC',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ========== SOS BUTTON ==========
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                        ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SafeRouteScreen(),
                                  ),
                                );
                              },
                               child: const Text("Find Safe Route"),
                        ),

                        const SizedBox(height: 20),
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return Container(
                            width:
                                200 + (_pulseController.value * (sosActive ? 0 : 15)),
                            height:
                                200 + (_pulseController.value * (sosActive ? 0 : 15)),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: sosActive
                                  ? []
                                  : [
                                      BoxShadow(
                                        color: Colors.red.withOpacity(
                                            0.15 + _pulseController.value * 0.15),
                                        blurRadius:
                                            20 + (_pulseController.value * 20),
                                        spreadRadius:
                                            5 + (_pulseController.value * 10),
                                      ),
                                    ],
                            ),
                            child: child,
                          );
                        },
                        child: GestureDetector(
                          onTap: sosActive ? null : () => triggerSOS(),
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: sosActive
                                    ? [
                                        Colors.grey.shade700,
                                        Colors.grey.shade900,
                                      ]
                                    : [
                                        const Color(0xFFE53935),
                                        const Color(0xFFB71C1C),
                                      ],
                              ),
                              border: Border.all(
                                color: sosActive
                                    ? Colors.grey.shade600
                                    : Colors.red.shade400,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  sosActive
                                      ? Icons.check_circle
                                      : Icons.warning_rounded,
                                  size: 44,
                                  color: Colors.white,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  sosActive ? 'ACTIVE' : 'SOS',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        sosActive
                            ? 'Your location is being shared'
                            : 'Tap button or hold Volume 5 sec',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),

                      if (sosActive) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: cancelSOS,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text("I'M SAFE"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ========== LOCATION INFO ==========
              if (locationText.isNotEmpty)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF151515),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.green.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            locationText,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ========== BOTTOM SECTION ==========
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151515),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isRecording
                          ? Colors.red.withOpacity(0.4)
                          : Colors.grey.withOpacity(0.15),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isRecording
                                  ? Colors.red.withOpacity(0.2)
                                  : Colors.orange.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.mic,
                              color: isRecording ? Colors.red : Colors.orange,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isRecording
                                    ? 'Recording Active'
                                    : 'Safety Recording',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                isRecording
                                    ? 'Audio evidence is being captured'
                                    : 'Start before a ride or walk',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          if (!isRecording)
                            GestureDetector(
                              onTap: startRecording,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'START',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: stopRecordingSafe,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade800,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'SAFE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () =>
                                      triggerSOS(triggerMethod: 'AUDIO_SOS'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'SOS',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      if (recordingStatus.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          recordingStatus,
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}