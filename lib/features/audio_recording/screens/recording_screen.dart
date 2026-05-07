import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/audio_provider.dart';
import '../../sos/providers/sos_provider.dart';
import '../../../shared/theme/app_theme.dart';

class RecordingScreen extends StatelessWidget {
  const RecordingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AudioProvider, SOSProvider>(
      builder: (context, audioProvider, sosProvider, _) {
        return Scaffold(
          backgroundColor: AppTheme.darkBg,
          appBar: AppBar(
            title: const Text('AUDIO SAFETY'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                // Instructions
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        audioProvider.isRecording
                            ? 'Recording in background...\n'
                              'You can lock your phone. '
                              'Use the notification to send SOS.'
                            : 'Start recording before a taxi ride, '
                              'walk, or any situation.\n'
                              'Recording continues in background.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Recording Status
                if (audioProvider.isRecording) ...[
                  // Animated recording indicator
                  _RecordingIndicator(duration: audioProvider.formattedDuration),
                  const SizedBox(height: 40),

                  // SOS + Send Recording Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        audioProvider.stopRecordingAndSend();
                        sosProvider.triggerSOS();
                      },
                      icon: const Icon(Icons.warning, size: 24),
                      label: const Text(
                        '🚨 SOS + SEND RECORDING',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Stop Recording (Safe) Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _confirmStopSafe(context, audioProvider);
                      },
                      icon: const Icon(Icons.stop, color: Colors.green),
                      label: const Text(
                        'STOP - I\'M SAFE (Delete Recording)',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Start Recording Button
                  GestureDetector(
                    onTap: () => audioProvider.startRecording(),
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.cardBg,
                        border: Border.all(
                          color: Colors.orange.shade700,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.2),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.mic,
                            size: 48,
                            color: Colors.orange,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'START',
                            style: TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tap to start recording',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],

                const Spacer(),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmStopSafe(BuildContext context, AudioProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        title: const Text(
          'Safe Ride?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'The recording will be permanently deleted. '
          'Are you sure you are safe?',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Continue Recording'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.stopRecordingSafe();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Yes, I\'m Safe'),
          ),
        ],
      ),
    );
  }
}

class _RecordingIndicator extends StatefulWidget {
  final String duration;
  const _RecordingIndicator({required this.duration});

  @override
  State<_RecordingIndicator> createState() => _RecordingIndicatorState();
}

class _RecordingIndicatorState extends State<_RecordingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            return Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withOpacity(0.1 + _controller.value * 0.15),
                border: Border.all(
                  color: Colors.red.withOpacity(0.5 + _controller.value * 0.5),
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.mic,
                size: 48,
                color: Colors.red,
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Text(
          widget.duration,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w300,
            color: Colors.white,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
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
              'RECORDING',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}