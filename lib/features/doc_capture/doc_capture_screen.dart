import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/router.dart';
import '../../core/constants.dart';
import '../../core/logger.dart';
import '../../services/permissions_service.dart';
import '../../state/session_controller.dart';
import '../../state/upload_controller.dart';
import 'camera_overlay.dart';

class DocCaptureScreen extends ConsumerStatefulWidget {
  const DocCaptureScreen({super.key});

  @override
  ConsumerState<DocCaptureScreen> createState() => _DocCaptureScreenState();
}

class _DocCaptureScreenState extends ConsumerState<DocCaptureScreen> {
  CameraController? _camera;
  bool _initializing = true;
  bool _recording = false;
  bool _busy = false;
  int _photoIndex = 0;
  String _prompt = '';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final perm = PermissionsService();
    final ok = await perm.camera();
    final mic = await perm.microphone();
    if (!ok) {
      _fail('Camera permission required');
      return;
    }
    try {
      final cams = await availableCameras();
      final back = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final ctrl = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: mic,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      try {
        await ctrl.initialize();
      } catch (_) {
        await ctrl.dispose();
        final fallback = CameraController(
          back,
          ResolutionPreset.high,
          enableAudio: mic,
        );
        await fallback.initialize();
        _camera = fallback;
      }
      _camera ??= ctrl;
      await _camera!.startVideoRecording();
      _recording = true;
      _setPromptForCurrent();
      if (mounted) setState(() => _initializing = false);
    } catch (e, st) {
      logE('camera', e, e, st);
      _fail('Failed to start camera: $e');
    }
  }

  void _setPromptForCurrent() {
    final s = ref.read(sessionProvider);
    if (s.selectedDocType == 1) {
      _prompt = s.frontCaptureMsg.isNotEmpty ? s.frontCaptureMsg : K.portraitMsg;
    } else {
      if (_photoIndex == 0) {
        _prompt = s.frontCaptureMsg.isNotEmpty ? s.frontCaptureMsg : K.frontMsg;
      } else {
        _prompt = s.backCaptureMsg.isNotEmpty ? s.backCaptureMsg : K.backMsg;
      }
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
    Navigator.of(context).pop();
  }

  Future<void> _shutter() async {
    if (_camera == null || _busy) return;
    setState(() => _busy = true);
    try {
      final tmp = await getTemporaryDirectory();
      final shot = await _camera!.takePicture();
      final session = ref.read(sessionProvider);
      final isFirst = _photoIndex == 0;
      final name = (session.selectedDocType == 1 || isFirst) ? 'front.jpg' : 'back.jpg';
      final dst = File('${tmp.path}/$name');
      if (await dst.exists()) await dst.delete();
      await File(shot.path).copy(dst.path);
      ref.read(sessionProvider.notifier).addFile(isFirst ? 'front' : 'back', dst);
      _photoIndex++;

      final needAnother = session.selectedDocType == 2 && _photoIndex < 2;
      if (needAnother) {
        _setPromptForCurrent();
        setState(() => _busy = false);
      } else {
        await _finalize();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.liveness);
        }
      }
    } catch (e) {
      logE('shutter', e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finalize() async {
    if (_recording && _camera != null) {
      try {
        final v = await _camera!.stopVideoRecording();
        _recording = false;
        final tmp = await getTemporaryDirectory();
        final dst = File('${tmp.path}/docvid.mp4');
        if (await dst.exists()) await dst.delete();
        await File(v.path).copy(dst.path);
        ref.read(sessionProvider.notifier).addFile('docvid', dst);
      } catch (e) {
        logE('stop-rec', e);
      }
    }
    final s = ref.read(sessionProvider);
    if (!s.offline) {
      final up = ref.read(uploadControllerProvider.notifier);
      for (final k in const ['front', 'back', 'docvid']) {
        final f = s.files[k];
        final url = s.uplUrls[k];
        if (f != null && url != null) up.enqueue(k, url, f);
      }
    }
  }

  @override
  void dispose() {
    () async {
      if (_recording && _camera != null) {
        try {
          await _camera!.stopVideoRecording();
        } catch (_) {}
      }
      await _camera?.dispose();
    }();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _initializing || _camera == null
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  Positioned.fill(child: CameraPreview(_camera!)),
                  const Positioned.fill(child: DocumentFrameOverlay()),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 24,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _prompt,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 32,
                    child: Center(
                      child: GestureDetector(
                        onTap: _shutter,
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.15),
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: Center(
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: _busy
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.black),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
