import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuisp8/shared/media_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('saves photos and creates persistent recording paths', () async {
    final documentsDirectory = await Directory.systemTemp.createTemp(
      'kuisp8_media_test_',
    );
    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProviderChannel,
          (call) async => documentsDirectory.path,
        );
    addTearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      await documentsDirectory.delete(recursive: true);
    });

    final savedPhoto = await MediaStorage.savePhoto(
      Uint8List.fromList([1, 2, 3]),
    );
    final recordingPath = await MediaStorage.newRecordingPath();
    await File(recordingPath).writeAsBytes([4, 5, 6]);
    final savedRecording = await MediaStorage.finishRecording(
      recordingPath: null,
      expectedPath: recordingPath,
    );

    expect(await File(savedPhoto).exists(), isTrue);
    expect(
      File(savedPhoto).parent.path,
      endsWith('${Platform.pathSeparator}foto'),
    );
    expect(savedPhoto, endsWith('.jpg'));
    expect(recordingPath, contains('${Platform.pathSeparator}rekaman'));
    expect(recordingPath, endsWith('.m4a'));
    final listedPhotos = await MediaStorage.listPhotos();
    expect(listedPhotos.single, savedPhoto);
    expect((await MediaStorage.listRecordings()).single, savedRecording);
  });
}
