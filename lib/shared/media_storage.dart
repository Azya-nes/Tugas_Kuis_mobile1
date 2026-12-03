import 'package:flutter/foundation.dart';

import 'media_storage_io.dart'
    if (dart.library.html) 'media_storage_web.dart'
    as platform_storage;

class MediaStorage {
  static String get saveLocation => platform_storage.saveLocation;

  static Future<String> savePhoto(Uint8List bytes) {
    return platform_storage.savePhoto(bytes, _fileName('foto', 'jpg'));
  }

  static Future<String> newRecordingPath() {
    return platform_storage.newRecordingPath(
      _fileName('suara', kIsWeb ? 'webm' : 'm4a'),
    );
  }

  static Future<String> finishRecording({
    required String? recordingPath,
    required String expectedPath,
  }) {
    return platform_storage.finishRecording(recordingPath, expectedPath);
  }

  static Future<List<String>> listPhotos() {
    return platform_storage.listPhotos();
  }

  static Future<List<String>> listRecordings() {
    return platform_storage.listRecordings();
  }

  static String displayName(String path) {
    return path.split(RegExp(r'[/\\]')).last;
  }

  static String _fileName(String prefix, String extension) {
    final now = DateTime.now();
    final timestamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}'
        '_${now.millisecond.toString().padLeft(3, '0')}';
    return '${prefix}_$timestamp.$extension';
  }
}
