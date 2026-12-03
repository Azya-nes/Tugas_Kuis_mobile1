import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const saveLocation =
    'Tersimpan di folder kelompok_pertanian_4 di penyimpanan aplikasi.';

Future<String> savePhoto(Uint8List bytes, String fileName) async {
  final directory = await _mediaDirectory('foto');
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<String> newRecordingPath(String fileName) async {
  final directory = await _mediaDirectory('rekaman');
  return '${directory.path}${Platform.pathSeparator}$fileName';
}

Future<String> finishRecording(
  String? recordingPath,
  String expectedPath,
) async {
  final path = recordingPath ?? expectedPath;
  final file = File(path);
  if (!await file.exists() || await file.length() == 0) {
    throw StateError('File rekaman tidak ditemukan atau kosong: $path');
  }
  return path;
}

Future<List<String>> listPhotos() => _listFiles('foto');

Future<List<String>> listRecordings() => _listFiles('rekaman');

Future<Directory> _mediaDirectory(String category) async {
  final documents = await _documentsDirectory();
  final directory = Directory(
    '${documents.path}${Platform.pathSeparator}'
    'kelompok_pertanian_4${Platform.pathSeparator}$category',
  );
  await directory.create(recursive: true);
  return directory;
}

Future<List<String>> _listFiles(String category) async {
  final directory = await _mediaDirectory(category);
  final files = await directory
      .list()
      .where((entity) => entity is File)
      .cast<File>()
      .toList();
  files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return files.map((file) => file.path).toList();
}

Future<Directory> _documentsDirectory() async {
  try {
    return await getApplicationDocumentsDirectory();
  } on MissingPluginException {
    if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
      rethrow;
    }

    final home =
        Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'];
    if (home == null || home.isEmpty) {
      throw StateError('Direktori home pengguna tidak tersedia.');
    }

    final fallback = Directory(
      '$home${Platform.pathSeparator}Documents'
      '${Platform.pathSeparator}Kuis Kelompok 4 Pertanian',
    );
    await fallback.create(recursive: true);
    return fallback;
  }
}
