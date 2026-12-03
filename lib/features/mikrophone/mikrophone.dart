import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../../shared/app_theme.dart';
import '../../shared/media_storage.dart';

class MikrophonePage extends StatefulWidget {
  const MikrophonePage({super.key, required this.isActive});

  final bool isActive;

  @override
  State<MikrophonePage> createState() => _MikrophonePageState();
}

class _MikrophonePageState extends State<MikrophonePage> {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  List<String> _savedRecordings = [];
  bool _isRecording = false;
  bool _isStarting = false;
  double _soundLevel = 0;
  String? _errorMessage;
  String? _recordingPath;

  @override
  void didUpdateWidget(covariant MikrophonePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive && _isRecording) {
      unawaited(_stopRecording());
    }
  }

  Future<void> _startRecording() async {
    setState(() {
      _isStarting = true;
      _errorMessage = null;
      _soundLevel = 0;
    });

    try {
      if (!await _recorder.hasPermission()) {
        throw StateError('Izin mikrofon ditolak.');
      }

      final path = await MediaStorage.newRecordingPath();
      await _recorder.start(
        RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc),
        path: path,
      );
      if (!mounted || !widget.isActive) {
        await _recorder.cancel();
        return;
      }
      _recordingPath = path;
      _amplitudeSubscription = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 150))
          .listen(
            _updateSoundLevel,
            onError: (Object error) {
              if (mounted) {
                setState(() => _errorMessage = 'Indikator suara gagal: $error');
              }
            },
          );
      setState(() => _isRecording = true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '$error'.replaceFirst('Bad state: ', '');
        _isRecording = false;
      });
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  void _updateSoundLevel(Amplitude amplitude) {
    final normalizedLevel = ((amplitude.current + 60) / 60).clamp(0, 1);
    if (mounted) setState(() => _soundLevel = normalizedLevel.toDouble());
  }

  Future<void> _stopRecording() async {
    await _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;
    try {
      final expectedPath = _recordingPath;
      if (expectedPath == null) {
        throw StateError('Lokasi berkas rekaman tidak ditemukan.');
      }
      final recordingPath = await _recorder.stop();
      await MediaStorage.finishRecording(
        recordingPath: recordingPath,
        expectedPath: expectedPath,
      );
      final recordings = await MediaStorage.listRecordings();
      if (mounted) setState(() => _savedRecordings = recordings);
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Rekaman gagal disimpan: $error');
      }
    } finally {
      _recordingPath = null;
      if (mounted) {
        setState(() {
          _isRecording = false;
          _soundLevel = 0;
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_amplitudeSubscription?.cancel());
    unawaited(_recorder.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final indicatorColor = _isRecording
        ? const Color(0xFFE55769)
        : AppColors.primary;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _MicrophoneHeading(),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 132 + (_isRecording ? _soundLevel * 28 : 0),
                  height: 132 + (_isRecording ? _soundLevel * 28 : 0),
                  decoration: BoxDecoration(
                    color: indicatorColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRecording ? Icons.mic : Icons.mic_none,
                    size: 62,
                    color: indicatorColor,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _isRecording ? 'Mendengarkan...' : 'Mikrofon siap',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isRecording
                      ? 'Suara ${(100 * _soundLevel).round()}%'
                      : 'Tekan tombol untuk mulai mengukur suara.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: _isRecording ? _soundLevel : 0,
                    minHeight: 9,
                    backgroundColor: const Color(0xFFF0F1F6),
                    color: indicatorColor,
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _isRecording
                    ? const Color(0xFFE55769)
                    : AppColors.primary,
              ),
              onPressed: _isStarting
                  ? null
                  : _isRecording
                  ? _stopRecording
                  : _startRecording,
              icon: _isStarting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isRecording ? Icons.stop : Icons.mic),
              label: Text(
                _isStarting
                    ? 'Menyiapkan rekaman...'
                    : _isRecording
                    ? 'Berhenti & simpan'
                    : 'Mulai merekam',
              ),
            ),
          ),
          if (_savedRecordings.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Rekaman tersimpan (${_savedRecordings.length})',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final recording in _savedRecordings.take(5))
              _SavedRecordingRow(file: recording),
          ],
          const SizedBox(height: 12),
          Text(
            MediaStorage.saveLocation,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SavedRecordingRow extends StatelessWidget {
  const _SavedRecordingRow({required this.file});

  final String file;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.audio_file_outlined, color: AppColors.primary),
      title: Text(
        MediaStorage.displayName(file),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      dense: true,
    );
  }
}

class _MicrophoneHeading extends StatelessWidget {
  const _MicrophoneHeading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FITUR 03',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Mikrophone',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Pantau indikator suara dari mikrofon.',
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        ),
      ],
    );
  }
}
