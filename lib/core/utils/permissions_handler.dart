import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

class PermissionsHandler {
  static Future<bool> requestAllPermissions(BuildContext context) async {
    final permissions = <Permission>[
      Permission.location,
      Permission.locationAlways,
      Permission.microphone,
      Permission.notification,
      Permission.phone,
      Permission.sms,
    ];

    Map<Permission, PermissionStatus> statuses = await permissions.request();

    bool allGranted = true;
    for (var entry in statuses.entries) {
      if (!entry.value.isGranted) {
        allGranted = false;
        if (entry.value.isPermanentlyDenied) {
          await _showPermissionDialog(context, entry.key);
        }
      }
    }

    return allGranted;
  }

  static Future<bool> checkLocationPermission() async {
    final status = await Permission.location.status;
    if (status.isGranted) {
      final bgStatus = await Permission.locationAlways.status;
      return bgStatus.isGranted;
    }
    return false;
  }

  static Future<bool> checkMicrophonePermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }

  static Future<void> _showPermissionDialog(
    BuildContext context, Permission permission,
  ) async {
    final permName = _getPermissionName(permission);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$permName Permission Required'),
        content: Text(
          'Deadrop needs $permName access for your safety. '
          'Please enable it in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  static String _getPermissionName(Permission permission) {
    switch (permission) {
      case Permission.location:
      case Permission.locationAlways:
        return 'Location';
      case Permission.microphone:
        return 'Microphone';
      case Permission.notification:
        return 'Notification';
      case Permission.phone:
        return 'Phone';
      case Permission.sms:
        return 'SMS';
      default:
        return 'Required';
    }
  }
}