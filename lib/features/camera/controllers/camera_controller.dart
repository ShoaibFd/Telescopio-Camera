// lib/features/camera/controllers/camera_controller.dart

import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart' as camera;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_constants.dart';

enum CameraStatus {
  uninitialized,
  initializing,
  ready,
  capturing,
  recording,
  error,
}

enum FlashMode { off, auto, on, torch }

class CameraState {
  final CameraStatus status;
  final camera.CameraController? controller;
  final List<camera.CameraDescription> cameras;
  final int selectedCameraIndex;
  final FlashMode flashMode;
  final double currentZoom;
  final double minZoom;
  final double maxZoom;
  final bool gridOverlayVisible;
  final int timerSeconds;
  final int? countdownValue;
  final bool isRecording;
  final Duration recordingDuration;
  final String? lastCapturePath;
  final String? error;
  final double exposureValue;
  final String aspectRatio;

  const CameraState({
    this.status = CameraStatus.uninitialized,
    this.controller,
    this.cameras = const [],
    this.selectedCameraIndex = 0,
    this.flashMode = FlashMode.off,
    this.currentZoom = 1.0,
    this.minZoom = 1.0,
    this.maxZoom = 8.0,
    this.gridOverlayVisible = false,
    this.timerSeconds = 0,
    this.countdownValue,
    this.isRecording = false,
    this.recordingDuration = Duration.zero,
    this.lastCapturePath,
    this.error,
    this.exposureValue = 0.0,
    this.aspectRatio = 'Full',
  });

  bool get isReady => status == CameraStatus.ready;
  bool get isFrontCamera => selectedCameraIndex == 1;
  camera.CameraDescription? get currentCamera =>
      cameras.isNotEmpty ? cameras[selectedCameraIndex] : null;

  CameraState copyWith({
    CameraStatus? status,
    camera.CameraController? controller,
    List<camera.CameraDescription>? cameras,
    int? selectedCameraIndex,
    FlashMode? flashMode,
    double? currentZoom,
    double? minZoom,
    double? maxZoom,
    bool? gridOverlayVisible,
    int? timerSeconds,
    int? countdownValue,
    bool? isRecording,
    Duration? recordingDuration,
    String? lastCapturePath,
    String? error,
    double? exposureValue,
    String? aspectRatio,
    bool clearCountdown = false,
    bool clearLastCapture = false,
    bool clearError = false,
    bool clearController = false,
  }) {
    return CameraState(
      status: status ?? this.status,
      controller: clearController ? null : (controller ?? this.controller),
      cameras: cameras ?? this.cameras,
      selectedCameraIndex: selectedCameraIndex ?? this.selectedCameraIndex,
      flashMode: flashMode ?? this.flashMode,
      currentZoom: currentZoom ?? this.currentZoom,
      minZoom: minZoom ?? this.minZoom,
      maxZoom: maxZoom ?? this.maxZoom,
      gridOverlayVisible: gridOverlayVisible ?? this.gridOverlayVisible,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      countdownValue:
          clearCountdown ? null : (countdownValue ?? this.countdownValue),
      isRecording: isRecording ?? this.isRecording,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      lastCapturePath:
          clearLastCapture ? null : (lastCapturePath ?? this.lastCapturePath),
      error: clearError ? null : (error ?? this.error),
      exposureValue: exposureValue ?? this.exposureValue,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }
}

class CameraNotifier extends StateNotifier<CameraState> {
  Timer? _countdownTimer;

  bool _initializing = false;

  bool _releaseRequested = false;

  CameraNotifier() : super(const CameraState());

  Future<void> initialize() async {
    if (_initializing) return;

    _initializing = true;
    _releaseRequested = false;

    state = state.copyWith(
      status: CameraStatus.initializing,
      clearError: true,
    );

    try {
      var cameras = state.cameras;
      if (cameras.isEmpty) {
        cameras = await camera.availableCameras();
      }

      if (_releaseRequested) {
        _finishInit();
        return;
      }

      if (cameras.isEmpty) {
        state = state.copyWith(
          status: CameraStatus.error,
          error: 'No cameras available on this device',
        );
        _finishInit();
        return;
      }

      state = state.copyWith(cameras: cameras);

      // Prefer the previously selected index, clamped to the list size.
      final desiredIndex =
          state.selectedCameraIndex.clamp(0, cameras.length - 1);
      await _initCamera(desiredIndex);
    } catch (e) {
      state = state.copyWith(
        status: CameraStatus.error,
        error: 'Failed to initialize camera: $e',
      );
      _finishInit();
    }
  }

  void _finishInit() {
    _initializing = false;
  }

  Future<void> _initCamera(int index) async {
    final cameras = state.cameras;
    if (cameras.isEmpty || index >= cameras.length) {
      _finishInit();
      return;
    }

    try {
      await state.controller?.dispose();
    } catch (_) {}

    if (_releaseRequested) {
      _finishInit();
      return;
    }

    final controller = camera.CameraController(
      cameras[index],
      camera.ResolutionPreset.max,
      enableAudio: false,
      imageFormatGroup: camera.ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();

      if (_releaseRequested || !mounted) {
        try {
          await controller.dispose();
        } catch (_) {}
        _finishInit();
        return;
      }

      final minZoom = await controller.getMinZoomLevel();
      final maxZoom = await controller.getMaxZoomLevel();
      await _applyFlashMode(controller, state.flashMode);

      if (_releaseRequested || !mounted) {
        try {
          await controller.dispose();
        } catch (_) {}
        _finishInit();
        return;
      }

      state = state.copyWith(
        controller: controller,
        selectedCameraIndex: index,
        status: CameraStatus.ready,
        minZoom: minZoom,
        maxZoom: maxZoom.clamp(minZoom, AppConstants.maxZoom),
        currentZoom: minZoom,
        clearError: true,
      );
    } catch (e) {
      try {
        await controller.dispose();
      } catch (_) {}
      if (!_releaseRequested) {
        state = state.copyWith(
          status: CameraStatus.error,
          error: 'Camera initialization failed: $e',
        );
      }
    } finally {
      _finishInit();
    }
  }

  Future<void> switchCamera() async {
    if (state.cameras.length < 2) return;
    if (_initializing) return;
    final newIndex = state.selectedCameraIndex == 0 ? 1 : 0;
    _initializing = true;
    _releaseRequested = false;
    try {
      await _initCamera(newIndex);
    } finally {
      _finishInit();
    }
  }

  void cycleFlash() {
    final newMode =
        state.flashMode == FlashMode.off ? FlashMode.torch : FlashMode.off;
    state = state.copyWith(flashMode: newMode);
    if (state.controller != null) {
      _applyFlashMode(state.controller!, newMode);
    }
  }

  Future<void> _applyFlashMode(
    camera.CameraController controller,
    FlashMode mode,
  ) async {
    try {
      switch (mode) {
        case FlashMode.off:
          await controller.setFlashMode(camera.FlashMode.off);
        case FlashMode.auto:
          await controller.setFlashMode(camera.FlashMode.auto);
        case FlashMode.on:
          await controller.setFlashMode(camera.FlashMode.always);
        case FlashMode.torch:
          await controller.setFlashMode(camera.FlashMode.torch);
      }
    } catch (_) {}
  }

  Future<void> setZoom(double zoom) async {
    final clamped = zoom.clamp(state.minZoom, state.maxZoom);
    try {
      await state.controller?.setZoomLevel(clamped);
      state = state.copyWith(currentZoom: clamped);
    } catch (_) {}
  }

  Future<void> setExposure(double value) async {
    try {
      await state.controller?.setExposureOffset(value);
      state = state.copyWith(exposureValue: value);
    } catch (_) {}
  }

  Future<void> setFocusPoint(Offset point) async {
    try {
      await state.controller?.setFocusPoint(point);
      await state.controller?.setExposurePoint(point);
    } catch (_) {}
  }

  void toggleGrid() {
    state = state.copyWith(gridOverlayVisible: !state.gridOverlayVisible);
  }

  void setTimer(int seconds) {
    state = state.copyWith(timerSeconds: seconds);
  }

  void setAspectRatio(String ratio) {
    state = state.copyWith(aspectRatio: ratio);
  }

  Future<void> capturePhoto() async {
    if (!state.isReady || state.controller == null) return;

    if (state.timerSeconds > 0) {
      await _runCountdown();
    }

    state = state.copyWith(status: CameraStatus.capturing);
    try {
      final file = await state.controller!.takePicture();
      final savedPath = await _saveMedia(file.path);
      state = state.copyWith(
        status: CameraStatus.ready,
        lastCapturePath: savedPath,
      );
    } catch (e) {
      state = state.copyWith(
        status: CameraStatus.ready,
        error: 'Capture failed: $e',
      );
    }
  }

  Future<void> _runCountdown() async {
    for (int i = state.timerSeconds; i > 0; i--) {
      state = state.copyWith(countdownValue: i);
      await Future.delayed(const Duration(seconds: 1));
    }
    state = state.copyWith(clearCountdown: true);
  }

  Future<String> _saveMedia(String tempPath) async {
    final dir = await getApplicationDocumentsDirectory();
    final TelescopioDir = Directory('${dir.path}/TelescopioCamera');
    if (!await TelescopioDir.exists())
      await TelescopioDir.create(recursive: true);

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final destPath = '${TelescopioDir.path}/TC_$timestamp.jpg';
    await File(tempPath).copy(destPath);
    return destPath;
  }

  Future<void> release() async {
    _releaseRequested = true;
    _initializing = false;

    if (mounted && state.flashMode != FlashMode.off) {
      state = state.copyWith(flashMode: FlashMode.off);
    }

    final controller = state.controller;
    if (controller != null) {
      await _powerDown(controller);

      if (mounted && state.controller == controller) {
        state = state.copyWith(
          clearController: true,
          status: CameraStatus.uninitialized,
        );
      }
    } else if (mounted && state.status != CameraStatus.error) {
      state = state.copyWith(status: CameraStatus.uninitialized);
    }
  }

  Future<void> _powerDown(camera.CameraController controller) async {
    try {
      if (controller.value.isInitialized) {
        await controller.setFlashMode(camera.FlashMode.off);
      }
    } catch (_) {}
    try {
      await controller.dispose();
    } catch (_) {}
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _releaseRequested = true;
    final controller = state.controller;
    if (controller != null) unawaited(_powerDown(controller));
    super.dispose();
  }
}

final cameraProvider = StateNotifierProvider<CameraNotifier, CameraState>((
  ref,
) {
  return CameraNotifier();
});

