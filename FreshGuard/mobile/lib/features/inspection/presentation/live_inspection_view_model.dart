import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../data/inspection_media.dart';

/// Lifecycle states of the live video inspection session.
enum LivePhase { idle, initializing, ready, recording, recorded, error }

/// Owns the [CameraController] lifecycle for the live inspection screen so the
/// widget tree stays declarative and camera resources are always released:
/// on retake, on navigation back, and when the app moves to the background.
///
/// The ViewModel never fabricates an analysis result; recording produces a
/// local file only until a video-analysis endpoint is approved.
class LiveInspectionViewModel extends ChangeNotifier {
  bool _disposed = false;
  CameraController? _controller;
  Timer? _ticker;

  LivePhase phase = LivePhase.idle;
  String? errorMessage;
  bool isFlashOn = false;
  int recordSeconds = 0;
  InspectionMediaInfo? recordedMedia;

  CameraController? get controller => _controller;
  bool get isRecording => phase == LivePhase.recording;

  /// Initializes the back camera without audio (no RECORD_AUDIO permission
  /// needed). Safe to call again after [handleAppPaused] or [discardRecording].
  Future<void> init() async {
    if (_disposed || _controller != null) return;
    _setPhase(LivePhase.initializing, error: null);
    try {
      final cameras = await availableCameras();
      if (_disposed) return;
      if (cameras.isEmpty) {
        _setPhase(LivePhase.error,
            error: 'لا توجد كاميرا متاحة على هذا الجهاز.');
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
      if (_disposed || _controller != controller) {
        try {
          await controller.dispose();
        } catch (_) {}
        return;
      }
      isFlashOn = false;
      _setPhase(LivePhase.ready, error: null);
    } on CameraException catch (error) {
      await _releaseController();
      _setPhase(LivePhase.error, error: _messageFor(error));
    } catch (_) {
      await _releaseController();
      _setPhase(
        LivePhase.error,
        error: 'تعذر تشغيل الكاميرا. أعد المحاولة أو راجع صلاحيات التطبيق.',
      );
    }
  }

  Future<void> toggleFlash() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        phase == LivePhase.recording) {
      return;
    }
    isFlashOn = !isFlashOn;
    try {
      await controller
          .setFlashMode(isFlashOn ? FlashMode.torch : FlashMode.off);
    } catch (_) {
      // Flash not supported on this device — keep the state harmless.
    }
    _notify();
  }

  Future<void> startRecording() async {
    final controller = _controller;
    if (controller == null || phase != LivePhase.ready) return;
    try {
      await controller.startVideoRecording();
      recordSeconds = 0;
      _setPhase(LivePhase.recording, error: null);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        recordSeconds++;
        _notify();
      });
    } on CameraException catch (error) {
      _setPhase(LivePhase.error, error: _messageFor(error));
    }
  }

  Future<void> stopRecording() async {
    if (phase != LivePhase.recording) return;
    _cancelTicker();
    try {
      final file = await _controller?.stopVideoRecording();
      recordSeconds = 0;
      if (file == null) {
        _setPhase(LivePhase.error, error: 'تعذر حفظ التسجيل. أعد المحاولة.');
        return;
      }
      final saved = File(file.path);
      final size = await saved.exists() ? await saved.length() : null;
      recordedMedia = InspectionMediaInfo(
        path: file.path,
        kind: InspectionMediaKind.video,
        sizeBytes: size,
      );
      // Free the camera while the recorded clip is previewed.
      await _releaseController();
      _setPhase(LivePhase.recorded, error: null);
    } on CameraException catch (error) {
      _setPhase(LivePhase.error, error: _messageFor(error));
    }
  }

  /// Deletes the recorded clip and returns the session to its initial state;
  /// the screen then calls [init] to restart the camera.
  Future<void> discardRecording() async {
    final path = recordedMedia?.path;
    recordedMedia = null;
    recordSeconds = 0;
    _cancelTicker();
    _setPhase(LivePhase.idle, error: null);
    await _deleteQuietly(path);
  }

  /// Releases camera hardware when the app is backgrounded. A recording in
  /// progress cannot survive losing the camera; the plugin aborts it on
  /// dispose and no partial result is exposed to the user.
  Future<void> handleAppPaused() async {
    if (_controller == null) return;
    _cancelTicker();
    recordSeconds = 0;
    await _releaseController();
    _setPhase(LivePhase.idle, error: null);
  }

  Future<void> _releaseController() async {
    final controller = _controller;
    _controller = null;
    try {
      await controller?.dispose();
    } catch (_) {}
  }

  Future<void> _deleteQuietly(String? path) async {
    try {
      if (path == null) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Cache cleanup must never surface as a user-facing error.
    }
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _setPhase(LivePhase value, {String? error}) {
    phase = value;
    errorMessage = error;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  String _messageFor(CameraException error) {
    final code = error.code.toLowerCase();
    if (code.contains('permission') || code.contains('accessdenied')) {
      return 'لم يتم منح صلاحية الكاميرا. امنح التطبيق إذن الكاميرا من إعدادات '
          'الجهاز ثم أعد المحاولة.';
    }
    return 'تعذر تشغيل الكاميرا (${error.code}). أعد المحاولة.';
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTicker();
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    super.dispose();
  }
}
