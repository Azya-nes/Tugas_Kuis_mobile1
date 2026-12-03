import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../shared/app_theme.dart';
import '../../shared/media_storage.dart';

class KameraPage extends StatefulWidget {
  const KameraPage({super.key, required this.isActive});

  final bool isActive;

  @override
  State<KameraPage> createState() => _KameraPageState();
}

class _KameraPageState extends State<KameraPage> {
  CameraController? _controller;
  Uint8List? _photoBytes;
  List<String> _savedPhotos = [];
  bool _isLoading = false;
  bool _isSavingPhoto = false;
  String? _errorMessage;

  @override
  void didUpdateWidget(covariant KameraPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      _closeCamera();
    }
  }

  Future<void> _openCamera() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Perangkat tidak memiliki kamera.');
      }

      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }
      if (!widget.isActive) {
        await controller.dispose();
        setState(() => _isLoading = false);
        return;
      }
      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    } on CameraException catch (error) {
      await controller?.dispose();
      if (!mounted) return;
      setState(() {
        _errorMessage = error.description ?? error.code;
        _isLoading = false;
      });
    } catch (error) {
      await controller?.dispose();
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Kamera tidak dapat dibuka: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() {
      _isSavingPhoto = true;
      _errorMessage = null;
    });
    try {
      final photo = await controller.takePicture();
      final photoBytes = await photo.readAsBytes();
      await MediaStorage.savePhoto(photoBytes);
      final photos = await MediaStorage.listPhotos();
      if (!mounted) return;
      setState(() {
        _photoBytes = photoBytes;
        _savedPhotos = photos;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Foto gagal diambil: ${error.description}',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Foto gagal disimpan: $error');
    } finally {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  Future<void> _closeCamera() async {
    final controller = _controller;
    _controller = null;
    if (controller != null) await controller.dispose();
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FeatureHeading(
            eyebrow: 'FITUR 01',
            title: 'Kamera',
            subtitle: 'Ambil momen langsung dari kamera perangkat.',
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 230),
            decoration: BoxDecoration(
              color: const Color(0xFF202A44),
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: controller != null && controller.value.isInitialized
                ? AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: CameraPreview(controller),
                  )
                : _photoBytes == null
                ? const _CameraPlaceholder()
                : Image.memory(_photoBytes!, fit: BoxFit.cover),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _InlineMessage(message: _errorMessage!, isError: true),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isLoading
                  ? null
                  : _isSavingPhoto
                  ? null
                  : controller == null
                  ? _openCamera
                  : _takePhoto,
              icon: _isLoading || _isSavingPhoto
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      controller == null
                          ? Icons.camera_alt_outlined
                          : Icons.photo_camera,
                    ),
              label: Text(
                _isLoading
                    ? 'Menyiapkan kamera...'
                    : _isSavingPhoto
                    ? 'Menyimpan foto...'
                    : controller == null
                    ? 'Mulai kamera'
                    : 'Ambil & simpan foto',
              ),
            ),
          ),
          if (controller != null) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                onPressed: _closeCamera,
                icon: const Icon(Icons.close),
                label: const Text('Tutup kamera'),
              ),
            ),
          ],
          if (_savedPhotos.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Foto tersimpan (${_savedPhotos.length})',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final photo in _savedPhotos.take(5))
              _SavedPhotoRow(file: photo),
          ],
          const SizedBox(height: 12),
          _InfoCard(icon: Icons.lock_outline, text: MediaStorage.saveLocation),
        ],
      ),
    );
  }
}

class _SavedPhotoRow extends StatelessWidget {
  const _SavedPhotoRow({required this.file});

  final String file;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 44,
          height: 44,
          color: AppColors.background,
          child: const Icon(Icons.image_outlined),
        ),
      ),
      title: Text(
        MediaStorage.displayName(file),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      dense: true,
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.camera_alt_outlined, color: Colors.white70, size: 54),
        SizedBox(height: 12),
        Text(
          'Pratinjau kamera',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 4),
        Text(
          'Tekan tombol di bawah untuk memulai',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _FeatureHeading extends StatelessWidget {
  const _FeatureHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.muted, fontSize: 14),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: TextStyle(
        color: isError ? Theme.of(context).colorScheme.error : AppColors.ink,
      ),
    );
  }
}
