import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../app/router.dart';
import '../../core/constants.dart';
import '../../core/logger.dart';
import '../../services/permissions_service.dart';
import '../../state/session_controller.dart';
import '../../state/upload_controller.dart';

class LivenessScreen extends ConsumerStatefulWidget {
  const LivenessScreen({super.key});

  @override
  ConsumerState<LivenessScreen> createState() => _LivenessScreenState();
}

class _LivenessScreenState extends ConsumerState<LivenessScreen> {
  CameraController? _camera;
  FaceDetector? _detector;
  bool _initializing = true;
  bool _recording = false;

  Color _bg = Colors.white;
  String _prompt = 'Please look at the camera';
  double _flashOpacity = 0;
  int _cIndex = 0;

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    try {
      await ScreenBrightness().setApplicationScreenBrightness(1.0);
    } catch (_) {}
    final perm = PermissionsService();
    final ok = await perm.camera();
    final mic = await perm.microphone();
    if (!ok) {
      _fail('Camera permission required');
      return;
    }
    try {
      final cams = await availableCameras();
      final front = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      final ctrl = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: mic,
      );
      await ctrl.initialize();
      _camera = ctrl;
      _detector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: false,
          enableLandmarks: false,
          performanceMode: FaceDetectorMode.fast,
        ),
      );
      await _camera!.startVideoRecording();
      _recording = true;

      if (mounted) setState(() => _initializing = false);
      await _waitForFaceOrTimeout();
      await _phaseA();
      await _phaseB();
      await _finalize();
      if (mounted) {
        final session = ref.read(sessionProvider);
        if (session.additionalField.isNotEmpty) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.additional);
        } else {
          Navigator.of(context).pushReplacementNamed(AppRoutes.submission);
        }
      }
    } catch (e, st) {
      logE('liveness', e, e, st);
      _fail('Camera failed: $e');
    }
  }

  Future<void> _waitForFaceOrTimeout() async {
    setState(() => _prompt = 'Center your face in the circle');
    final c = Completer<void>();
    Timer? t;
    t = Timer(const Duration(seconds: 12), () {
      if (!c.isCompleted) c.complete();
    });
    try {
      await _camera!.startImageStream((image) async {
        if (c.isCompleted) return;
        try {
          final input = _toInputImage(image);
          if (input == null) return;
          final faces = await _detector!.processImage(input);
          if (faces.isNotEmpty && !c.isCompleted) c.complete();
        } catch (_) {}
      });
    } catch (e) {
      logE('face-stream', e);
    }
    await c.future;
    t.cancel();
    try {
      await _camera!.stopImageStream();
    } catch (_) {}
  }

  InputImage? _toInputImage(CameraImage image) {
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final p in image.planes) {
        allBytes.putUint8List(p.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();
      final rotation = InputImageRotationValue.fromRawValue(
              _camera!.description.sensorOrientation) ??
          InputImageRotation.rotation0deg;
      final format = InputImageFormatValue.fromRawValue(image.format.raw) ??
          InputImageFormat.nv21;
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _phaseA() async {
    for (final prompt in K.headPrompts) {
      if (!mounted) return;
      setState(() => _prompt = prompt);
      await Future.delayed(const Duration(seconds: 4));
      await Future.delayed(const Duration(milliseconds: 500));
      await _flash();
      try {
        await _camera!.takePicture();
      } catch (e) {
        logE('phaseA-pic', e);
      }
    }
  }

  Future<void> _phaseB() async {
    if (!mounted) return;
    setState(() {
      _prompt = 'Remain still and look at the camera';
      _bg = Colors.white;
      _cIndex = 0;
    });
    await Future.delayed(const Duration(milliseconds: 400));
    await _captureColorPhoto();
    final colors = ref.read(sessionProvider).livenessColors;
    for (final hex in colors) {
      if (!mounted) return;
      setState(() => _bg = _parseHex(hex));
      await Future.delayed(const Duration(milliseconds: 300));
      await _captureColorPhoto();
    }
  }

  Future<void> _captureColorPhoto() async {
    try {
      _cIndex++;
      final shot = await _camera!.takePicture();
      final tmp = await getTemporaryDirectory();
      final name = 'c$_cIndex.jpg';
      final dst = File('${tmp.path}/$name');
      if (await dst.exists()) await dst.delete();
      await File(shot.path).copy(dst.path);
      ref.read(sessionProvider.notifier).addFile('c$_cIndex', dst);
    } catch (e) {
      logE('color-pic', e);
    }
  }

  Color _parseHex(String hex) {
    var h = hex.replaceAll('#', '');
    if (h.length == 6) h = 'FF$h';
    return Color(int.parse(h, radix: 16));
  }

  Future<void> _flash() async {
    if (!mounted) return;
    setState(() => _flashOpacity = 1.0);
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() => _flashOpacity = 0);
    await Future.delayed(const Duration(milliseconds: 80));
  }

  Future<void> _finalize() async {
    if (_recording && _camera != null) {
      try {
        final v = await _camera!.stopVideoRecording();
        _recording = false;
        final tmp = await getTemporaryDirectory();
        final dst = File('${tmp.path}/selfvid.mp4');
        if (await dst.exists()) await dst.delete();
        await File(v.path).copy(dst.path);
        ref.read(sessionProvider.notifier).addFile('selfvid', dst);
      } catch (e) {
        logE('stop-selfvid', e);
      }
    }
    final s = ref.read(sessionProvider);
    if (!s.offline) {
      final up = ref.read(uploadControllerProvider.notifier);
      for (final k in const ['selfvid', 'c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7']) {
        final f = s.files[k];
        final url = s.uplUrls[k];
        if (f != null && url != null) up.enqueue(k, url, f);
      }
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    () async {
      try {
        await ScreenBrightness().resetApplicationScreenBrightness();
      } catch (_) {}
      if (_recording && _camera != null) {
        try {
          await _camera!.stopVideoRecording();
        } catch (_) {}
      }
      await _camera?.dispose();
      await _detector?.close();
    }();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData.light(useMaterial3: true),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: _initializing || _camera == null
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _prompt,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          LayoutBuilder(builder: (context, c) {
                            final size = c.maxWidth * 0.75;
                            return ClipOval(
                              child: SizedBox(
                                width: size,
                                height: size,
                                child: CameraPreview(_camera!),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _flashOpacity,
                        duration: const Duration(milliseconds: 100),
                        child: Container(color: Colors.white),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
