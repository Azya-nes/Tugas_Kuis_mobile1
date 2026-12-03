import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const saveLocation =
    'File diunduh melalui browser dan dapat ditemukan di folder Unduhan.';

final List<String> _photos = [];
final List<String> _recordings = [];

Future<String> savePhoto(Uint8List bytes, String fileName) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'image/jpeg'),
  );
  final url = web.URL.createObjectURL(blob);
  _download(url, fileName);
  _photos.insert(0, fileName);
  return fileName;
}

Future<String> newRecordingPath(String fileName) async => fileName;

Future<String> finishRecording(
  String? recordingPath,
  String expectedPath,
) async {
  if (recordingPath == null || !recordingPath.startsWith('blob:')) {
    throw StateError('Data rekaman browser tidak tersedia.');
  }
  _download(recordingPath, expectedPath);
  _recordings.insert(0, expectedPath);
  return expectedPath;
}

Future<List<String>> listPhotos() async => List.unmodifiable(_photos);

Future<List<String>> listRecordings() async => List.unmodifiable(_recordings);

void _download(String url, String fileName) {
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  final body = web.document.body;
  if (body == null) {
    throw StateError('Halaman browser belum siap untuk mengunduh file.');
  }
  body.appendChild(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(seconds: 2), () => web.URL.revokeObjectURL(url));
}
