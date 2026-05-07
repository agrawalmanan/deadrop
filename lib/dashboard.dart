import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:ui_web' as ui;
import 'dart:html' hide VoidCallback;
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const DashboardApp());
}

class DashboardApp extends StatelessWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Deadrop Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? selectedEventId;
  Map<String, dynamic>? selectedEventData;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ========== TOP BAR ==========
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF111111),
              border: Border(
                bottom: BorderSide(color: Color(0xFF222222), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.red.shade700, Colors.red.shade900],
                    ),
                  ),
                  child: const Icon(Icons.shield, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DEADROP',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 6,
                      ),
                    ),
                    Text(
                      'Command Center',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                const Spacer(),

                // Live stats
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('sos_events')
                      .where('status', isEqualTo: 'ACTIVE')
                      .snapshots(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.docs.length ?? 0;
                    return _StatBadge(
                      icon: Icons.warning,
                      label: 'Active Alerts',
                      value: '$count',
                      color: count > 0 ? Colors.red : Colors.green,
                      isAlert: count > 0,
                    );
                  },
                ),

                const SizedBox(width: 16),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('sos_events')
                      .where('status', isEqualTo: 'RESOLVED')
                      .snapshots(),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.docs.length ?? 0;
                    return _StatBadge(
                      icon: Icons.check_circle,
                      label: 'Resolved',
                      value: '$count',
                      color: Colors.green,
                      isAlert: false,
                    );
                  },
                ),

                const SizedBox(width: 16),

                // Clock
                StreamBuilder(
                  stream: Stream.periodic(const Duration(seconds: 1)),
                  builder: (context, snapshot) {
                    final now = DateTime.now();
                    final time =
                        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        time,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontFamily: 'monospace',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // ========== MAIN CONTENT ==========
          Expanded(
            child: Row(
              children: [
                // ========== LEFT PANEL ==========
                Container(
                  width: 380,
                  decoration: const BoxDecoration(
                    color: Color(0xFF111111),
                    border: Border(
                      right: BorderSide(color: Color(0xFF222222), width: 1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Active section header
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'ACTIVE ALERTS',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 3,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Active alerts list
                      Expanded(
                        flex: 3,
                        child: _AlertsList(
                          status: 'ACTIVE',
                          isActive: true,
                          selectedEventId: selectedEventId,
                          onSelect: (id, data) {
                            setState(() {
                              selectedEventId = id;
                              selectedEventData = data;
                            });
                          },
                        ),
                      ),

                      // Divider
                      Container(
                        height: 1,
                        color: const Color(0xFF222222),
                      ),

                      // Resolved section header
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'RESOLVED',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 3,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Resolved list
                      Expanded(
                        flex: 2,
                        child: _AlertsList(
                          status: 'RESOLVED',
                          isActive: false,
                          selectedEventId: selectedEventId,
                          onSelect: (id, data) {
                            setState(() {
                              selectedEventId = id;
                              selectedEventData = data;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // ========== RIGHT PANEL ==========
                Expanded(
                  child: selectedEventId != null && selectedEventData != null
                      ? _DetailPanel(
                          docId: selectedEventId!,
                          data: selectedEventData!,
                          onResolve: () {
                            FirebaseFirestore.instance
                                .collection('sos_events')
                                .doc(selectedEventId)
                                .update({
                              'status': 'RESOLVED',
                              'resolvedAt': FieldValue.serverTimestamp(),
                            });
                            setState(() {
                              selectedEventId = null;
                              selectedEventData = null;
                            });
                          },
                        )
                      : _EmptyDetailPanel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ========== STAT BADGE ==========
class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isAlert;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isAlert,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: color.withOpacity(0.7),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ========== ALERTS LIST ==========
class _AlertsList extends StatelessWidget {
  final String status;
  final bool isActive;
  final String? selectedEventId;
  final Function(String, Map<String, dynamic>) onSelect;

  const _AlertsList({
    required this.status,
    required this.isActive,
    required this.selectedEventId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sos_events')
          .where('status', isEqualTo: status)
          .orderBy('triggeredAt', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error loading',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isActive ? Icons.check_circle : Icons.history,
                  color: Colors.grey.shade800,
                  size: 36,
                ),
                const SizedBox(height: 8),
                Text(
                  isActive ? 'No active alerts' : 'No history',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final isSelected = selectedEventId == doc.id;

            return _AlertCard(
              data: data,
              isActive: isActive,
              isSelected: isSelected,
              onTap: () => onSelect(doc.id, data),
            );
          },
        );
      },
    );
  }
}

// ========== ALERT CARD ==========
class _AlertCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isActive;
  final bool isSelected;
  final VoidCallback onTap;

  const _AlertCard({
    required this.data,
    required this.isActive,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final method = data['triggerMethod'] ?? 'Unknown';
    final userName = data['userName'] ?? 'Unknown User';
    final audioUrl = data['audioRecordingUrl'];
    final triggeredAt = data['triggeredAt'] as Timestamp?;

    String timeText = '';
    if (triggeredAt != null) {
      final date = triggeredAt.toDate();
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 1) {
        timeText = 'Just now';
      } else if (diff.inMinutes < 60) {
        timeText = '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        timeText = '${diff.inHours}h ago';
      } else {
        timeText =
            '${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      }
    }

    IconData methodIcon;
    switch (method) {
      case 'VOLUME_BUTTON':
        methodIcon = Icons.volume_up;
        break;
      case 'AUDIO_SOS':
        methodIcon = Icons.mic;
        break;
      default:
        methodIcon = Icons.touch_app;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (isActive
                  ? Colors.red.withOpacity(0.15)
                  : Colors.green.withOpacity(0.1))
              : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? (isActive ? Colors.red.shade700 : Colors.green.shade700)
                : const Color(0xFF252525),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive ? Colors.red : Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    userName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (audioUrl != null)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child:
                        const Icon(Icons.mic, color: Colors.orange, size: 12),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(methodIcon, color: Colors.grey, size: 14),
                const SizedBox(width: 6),
                Text(
                  method,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Text(
                  timeText,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ========== EMPTY DETAIL PANEL ==========
class _EmptyDetailPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map, color: Colors.grey.shade800, size: 64),
            const SizedBox(height: 16),
            Text(
              'Select an alert to view details',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Click on any alert from the left panel',
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ========== DETAIL PANEL ==========
class _DetailPanel extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final VoidCallback onResolve;

  const _DetailPanel({
    required this.docId,
    required this.data,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final lat = data['latitude'];
    final lng = data['longitude'];
    final method = data['triggerMethod'] ?? 'Unknown';
    final audioUrl = data['audioRecordingUrl'];
    final accuracy = data['accuracy'];
    final userName = data['userName'] ?? 'Unknown User';
    final isActive = data['status'] == 'ACTIVE';

    // Register map view
    if (lat != null && lng != null) {
      final String viewId = 'map-detail-$docId';
      // ignore: undefined_prefixed_name
      ui.platformViewRegistry.registerViewFactory(
        viewId,
        (int viewId) => IFrameElement()
          ..width = '100%'
          ..height = '100%'
          ..src =
              'https://maps.google.com/maps?q=$lat,$lng&z=16&output=embed'
          ..style.border = 'none',
      );
    }

    return Container(
      color: const Color(0xFF0A0A0A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Detail header
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFF111111),
              border: Border(
                bottom: BorderSide(color: Color(0xFF222222), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? Colors.red.withOpacity(0.2)
                        : Colors.green.withOpacity(0.2),
                  ),
                  child: Icon(
                    isActive ? Icons.warning : Icons.check_circle,
                    color: isActive ? Colors.red : Colors.green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? Colors.red.withOpacity(0.2)
                                  : Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isActive ? 'ACTIVE' : 'RESOLVED',
                              style: TextStyle(
                                color: isActive ? Colors.red : Colors.green,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'via $method',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isActive)
                  ElevatedButton.icon(
                    onPressed: onResolve,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('RESOLVE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Map
                  if (lat != null && lng != null) ...[
                    const Text(
                      'LOCATION',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 350,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF252525)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: HtmlElementView(
                            viewType: 'map-detail-$docId'),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Coordinate chips
                    Row(
                      children: [
                        _InfoChip(
                          icon: Icons.location_on,
                          label: 'Lat',
                          value: (lat as num).toStringAsFixed(6),
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        _InfoChip(
                          icon: Icons.location_on,
                          label: 'Lng',
                          value: (lng as num).toStringAsFixed(6),
                          color: Colors.blue,
                        ),
                        if (accuracy != null) ...[
                          const SizedBox(width: 8),
                          _InfoChip(
                            icon: Icons.gps_fixed,
                            label: 'Accuracy',
                            value:
                                '${(accuracy as num).toStringAsFixed(1)}m',
                            color: Colors.orange,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Audio
                  if (audioUrl != null) ...[
                    const Text(
                      'AUDIO EVIDENCE',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF151515),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.orange.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.mic,
                                color: Colors.orange, size: 20),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Audio Recording Available',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Click to listen to evidence',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              window.open(audioUrl, '_blank');
                            },
                            icon: const Icon(Icons.play_arrow, size: 16),
                            label: const Text('PLAY'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Location trail
                  const Text(
                    'LOCATION TRAIL',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: const Color(0xFF151515),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF252525)),
                    ),
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('sos_events')
                          .doc(docId)
                          .collection('location_trail')
                          .orderBy('timestamp', descending: true)
                          .limit(30)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData ||
                            snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              'No location trail data',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            final loc = snapshot.data!.docs[index].data()
                                as Map<String, dynamic>;
                            final locLat = loc['latitude'] as num?;
                            final locLng = loc['longitude'] as num?;
                            final speed = loc['speed'] as num?;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.green.withOpacity(
                                          1 - (index * 0.03).clamp(0, 0.7)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${locLat?.toStringAsFixed(5)}, ${locLng?.toStringAsFixed(5)}',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  const Spacer(),
                                  if (speed != null)
                                    Text(
                                      '${speed.toStringAsFixed(1)} m/s',
                                      style: const TextStyle(
                                        color: Colors.white38,
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== INFO CHIP ==========
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color.withOpacity(0.7),
                  fontSize: 9,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}