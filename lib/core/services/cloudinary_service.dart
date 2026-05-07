import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';

class CloudinaryService {
  // Replace with your actual credentials
  static const String cloudName = 'your-cloud-name';
  static const String uploadPreset = 'deadrop_audio';

  static final CloudinaryPublic _cloudinary = CloudinaryPublic(
    cloudName,
    uploadPreset,
    cache: false,
  );

  // Upload audio recording
  static Future<String?> uploadAudio(String filePath) async {
    try {
      final file = File(filePath);

      final response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          file.path,
          resourceType: CloudinaryResourceType.Video,
          // Audio files use "Video" resource type in Cloudinary
          folder: 'deadrop/recordings',
          tags: ['audio', 'sos-recording'],
        ),
      );

      print('Audio uploaded: ${response.secureUrl}');
      return response.secureUrl;

    } catch (e) {
      print('Cloudinary upload failed: $e');
      return null;
    }
  }

  // Delete audio recording
  static Future<void> deleteAudio(String publicId) async {
    // Deletion requires server-side API call
    // We will handle this via a simple backend or skip deletion
    print('Delete requested for: $publicId');
  }
}