import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../sos/providers/sos_provider.dart';
import '../../audio_recording/providers/audio_provider.dart';
import '../../../shared/theme/app_theme.dart';

class StatusCardWidget extends StatelessWidget {
  const StatusCardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<SOSProvider, AudioProvider>(
      builder: (context, sos, audio, _) {
        final isProtected = !sos.isSOSActive;
        
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isProtected 
                  ? AppTheme.accentGreen.withOpacity(0.3)
                  : AppTheme.dangerRed.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isProtected 
                      ? AppTheme.accentGreen.withOpacity(0.2)
                      : AppTheme.dangerRed.withOpacity(0.2),
                ),
                child: Icon(
                  isProtected ? Icons.shield : Icons.warning,
                  color: isProtected ? AppTheme.accentGreen : AppTheme.dangerRed,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isProtected ? 'Protected' : 'SOS Active',
                      style: TextStyle(
                        color: isProtected 
                            ? AppTheme.accentGreen 
                            : AppTheme.dangerRed,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isProtected 
                          ? 'All systems active and monitoring'
                          : 'Emergency services alerted',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (audio.isRecording)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.mic, color: Colors.red, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'REC',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}