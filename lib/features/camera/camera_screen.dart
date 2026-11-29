// lib/features/camera/screens/camera_screen.dart

import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../ads/ads_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_router.dart';
import '../../../core/utils/app_providers.dart';
import '../../../shared/widgets/app_widgets.dart';
import 'controllers/camera_controller.dart' as cc;

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  double _baseZoom = 1.0;
  Offset? _focusPoint;
  bool _showFocusRing = false;
  late AnimationController _focusAnimController;
  late Animation<double> _focusAnim;

  /// Captured up front on purpose: [release] has to run from `dispose()`, and
  /// `ref` must not be read once the element has started unmounting.
  late final cc.CameraNotifier _camera;

  // Single capture mode - photo only

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _focusAnimController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _focusAnim = Tween<double>(begin: 1.3, end: 1.0).animate(
      CurvedAnimation(parent: _focusAnimController, curve: Curves.easeOut),
    );

    _camera = ref.read(cc.cameraProvider.notifier);
    Future.microtask(() => _camera.initialize());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // Backgrounding does NOT dispose this screen, so nothing else would turn
      // the torch off - this is the path where the LED used to stay lit while
      // the app sat in the background.
      unawaited(_camera.release());
    } else if (state == AppLifecycleState.resumed) {
      // release() closed the session, so it has to be opened again here.
      unawaited(_camera.initialize());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusAnimController.dispose();
    // Leaving the viewfinder: power the LED down and release the session so
    // the torch cannot stay on behind another screen.
    unawaited(_camera.release());
    // The viewfinder runs in immersiveSticky, which hides the navigation bar
    // and zeroes MediaQuery.padding.bottom. The screens below this one are
    // already mounted, so their banners cannot re-ask for edge-to-edge
    // themselves (initState does not run again) - without this line the
    // Home / Settings / Gallery banner kept ending up under the nav buttons
    // after every visit to the camera.
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _onTapFocus(TapDownDetails details, Size previewSize) async {
    final controller = ref.read(cc.cameraProvider).controller;
    if (controller == null || !controller.value.isInitialized) return;

    final offset = Offset(
      details.localPosition.dx / previewSize.width,
      details.localPosition.dy / previewSize.height,
    );

    setState(() {
      _focusPoint = details.localPosition;
      _showFocusRing = true;
    });

    _focusAnimController.forward(from: 0);
    ref.read(cc.cameraProvider.notifier).setFocusPoint(offset);

    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _showFocusRing = false);
  }

  void _onPinchZoom(ScaleUpdateDetails details) {
    if (details.pointerCount < 2) return;
    final notifier = ref.read(cc.cameraProvider.notifier);
    final state = ref.read(cc.cameraProvider);
    final newZoom = (_baseZoom * details.scale).clamp(
      state.minZoom,
      state.maxZoom,
    );
    notifier.setZoom(newZoom);
  }

  @override
  Widget build(BuildContext context) {
    final camState = ref.watch(cc.cameraProvider);
    final settings = ref.watch(appSettingsProvider);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera Preview ──────────────────────────────────────────────
          if (camState.isReady && camState.controller != null)
            _buildCameraPreview(camState, size)
          else
            _buildCameraPlaceholder(camState),

          // ── Focus Ring ──────────────────────────────────────────────────
          if (_showFocusRing && _focusPoint != null)
            _buildFocusRing(_focusPoint!),

          // ── Grid Overlay ────────────────────────────────────────────────
          if (settings.gridOverlay && camState.isReady) const _GridOverlay(),

          // ── Countdown Overlay ───────────────────────────────────────────
          if (camState.countdownValue != null)
            _buildCountdownOverlay(camState.countdownValue!),

          // ── Top Controls ────────────────────────────────────────────────
          SafeArea(child: _buildTopBar(camState, settings, size)),

          // ── Right Side Controls ─────────────────────────────────────────
          Positioned(
            right: 16,
            top: 0,
            bottom: 0,
            child: SafeArea(child: _buildRightControls(camState)),
          ),

          // ── Bottom Controls ─────────────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomBar(camState),
          ),

          // ── Loading Overlay ─────────────────────────────────────────────
          if (camState.status == cc.CameraStatus.initializing)
            const LoadingOverlay(message: 'Initializing camera...'),
        ],
      ),
    );
  }

  Widget _buildCameraPreview(cc.CameraState camState, Size size) {
    final controller = camState.controller!;
    return GestureDetector(
      onTapDown: (details) => _onTapFocus(details, size),
      onScaleStart: (_) => _baseZoom = camState.currentZoom,
      onScaleUpdate: _onPinchZoom,
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.previewSize?.height ?? size.width,
            height: controller.value.previewSize?.width ?? size.height,
            child: CameraPreview(controller),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPlaceholder(cc.CameraState camState) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (camState.status == cc.CameraStatus.error) ...[
              const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.textMuted,
                size: 48,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  camState.error ?? 'Camera unavailable',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AccentButton(
                label: 'Retry',
                onTap: () => ref.read(cc.cameraProvider.notifier).initialize(),
                width: 140,
              ),
            ] else
              const CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    cc.CameraState camState,
    AppSettings settings,
    Size size,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _AspectRatioPill(
            current: camState.aspectRatio,
            onChanged: (r) =>
                ref.read(cc.cameraProvider.notifier).setAspectRatio(r),
          ),
          const SizedBox(width: 8),
          _HdrPill(),
        ],
      ),
    );
  }

  Widget _buildRightControls(cc.CameraState camState) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Flash
        CameraControlButton(
          icon: _flashIcon(camState.flashMode),
          onTap: () => ref.read(cc.cameraProvider.notifier).cycleFlash(),
          isActive: camState.flashMode != cc.FlashMode.off,
          activeColor: AppColors.warning,
          label: null,
        ),
        const SizedBox(height: 20),

        // Grid
        CameraControlButton(
          icon: Icons.grid_on_rounded,
          onTap: () => ref.read(cc.cameraProvider.notifier).toggleGrid(),
          isActive: ref.watch(appSettingsProvider).gridOverlay,
          label: 'Grid',
        ),
        const SizedBox(height: 20),

        // Timer
        _TimerButton(
          current: camState.timerSeconds,
          onTap: () => _showTimerPicker(camState),
        ),
        const SizedBox(height: 20),

        // Exposure
        _ExposureButton(
          value: camState.exposureValue,
          onTap: () => _showExposureSlider(camState),
        ),
      ],
    );
  }

  Widget _buildBottomBar(cc.CameraState camState) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black, Colors.transparent],
          stops: [0.0, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Zoom slider
              if (camState.isReady)
                _ZoomSlider(
                  value: camState.currentZoom,
                  min: camState.minZoom,
                  max: camState.maxZoom,
                  onChanged: (v) =>
                      ref.read(cc.cameraProvider.notifier).setZoom(v),
                ),

              const SizedBox(height: 24),

              // Main capture row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Last capture thumbnail
                  _LastCaptureThumbnail(
                    path: camState.lastCapturePath,
                    onTap: () {
                      if (camState.lastCapturePath == null) return;
                      final nav = Navigator.of(context);
                      final path = camState.lastCapturePath!;
                      AdsService.instance.showInterstitialThen(
                        () => nav.pushNamed(
                          AppRouter.preview,
                          arguments: {'path': path, 'isVideo': false},
                        ),
                      );
                    },
                  ),

                  // Capture button
                  CaptureButton(
                    onTap: () => ref.read(cc.cameraProvider.notifier).capturePhoto(),
                    isRecording: false,
                  ),

                  // Flip camera
                  GestureDetector(
                    onTap: () =>
                        ref.read(cc.cameraProvider.notifier).switchCamera(),
                    child: GlassContainer(
                      padding: const EdgeInsets.all(14),
                      borderRadius: BorderRadius.circular(50),
                      child: const Icon(
                        Icons.cameraswitch_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFocusRing(Offset position) {
    return Positioned(
      left: position.dx - 35,
      top: position.dy - 35,
      child: ScaleTransition(
        scale: _focusAnim,
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.focusRing, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Corner marks
              ..._cornerMarks(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cornerMarks() {
    const size = 12.0;
    const color = AppColors.focusRing;
    const thickness = 2.0;

    return [
      const Positioned(
        top: 0,
        left: 0,
        child: _CornerMark(size, color, thickness, 0),
      ),
      const Positioned(
        top: 0,
        right: 0,
        child: _CornerMark(size, color, thickness, 1),
      ),
      const Positioned(
        bottom: 0,
        left: 0,
        child: _CornerMark(size, color, thickness, 2),
      ),
      const Positioned(
        bottom: 0,
        right: 0,
        child: _CornerMark(size, color, thickness, 3),
      ),
    ];
  }

  Widget _buildCountdownOverlay(int value) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 120,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  IconData _flashIcon(cc.FlashMode mode) {
    switch (mode) {
      case cc.FlashMode.off:
        return Icons.flash_off_rounded;
      case cc.FlashMode.torch:
        return Icons.highlight_rounded;
      default:
        return Icons.flash_off_rounded;
    }
  }

  void _showTimerPicker(cc.CameraState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      // Sheets deliberately run to the very bottom edge of the screen, so the
      // content itself has to claim the navigation inset - otherwise the last
      // row of options sits under the nav buttons.
      builder: (_) => SafeArea(
        top: false,
        child: _TimerPickerSheet(
          current: state.timerSeconds,
          onSelected: (s) {
            ref.read(cc.cameraProvider.notifier).setTimer(s);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showExposureSlider(cc.CameraState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: _ExposureSheet(
          value: state.exposureValue,
          onChanged: (v) =>
              ref.read(cc.cameraProvider.notifier).setExposure(v),
        ),
      ),
    );
  }
}

// ── Subwidgets ─────────────────────────────────────────────────────────────────

class _CornerMark extends StatelessWidget {
  final double size;
  final Color color;
  final double thickness;
  final int corner; // 0=TL, 1=TR, 2=BL, 3=BR

  const _CornerMark(this.size, this.color, this.thickness, this.corner);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CornerPainter(color, thickness, corner)),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final int corner;
  _CornerPainter(this.color, this.thickness, this.corner);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;
    final path = Path();

    switch (corner) {
      case 0: // TL
        path.moveTo(0, h);
        path.lineTo(0, 0);
        path.lineTo(w, 0);
      case 1: // TR
        path.moveTo(0, 0);
        path.lineTo(w, 0);
        path.lineTo(w, h);
      case 2: // BL
        path.moveTo(0, 0);
        path.lineTo(0, h);
        path.lineTo(w, h);
      case 3: // BR
        path.moveTo(w, 0);
        path.lineTo(w, h);
        path.lineTo(0, h);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

class _GridOverlay extends StatelessWidget {
  const _GridOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: MediaQuery.of(context).size,
        painter: _GridPainter(),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..strokeWidth = 0.8;

    // 3x3 grid
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(size.width * i / 3, 0),
        Offset(size.width * i / 3, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, size.height * i / 3),
        Offset(size.width, size.height * i / 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

class _ZoomSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _ZoomSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(100),
      child: Row(
        children: [
          const Icon(Icons.remove, color: Colors.white54, size: 18),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: AppColors.accent,
                inactiveTrackColor: Colors.white24,
                thumbColor: Colors.white,
                overlayColor: AppColors.accent.withOpacity(0.2),
              ),
              child: Slider(
                value: value,
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
          const Icon(Icons.add, color: Colors.white54, size: 18),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${value.toStringAsFixed(1)}x',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LastCaptureThumbnail extends StatelessWidget {
  final String? path;
  final VoidCallback onTap;

  const _LastCaptureThumbnail({this.path, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          color: Colors.white12,
        ),
        child: path != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(File(path!), fit: BoxFit.cover),
              )
            : const Icon(Icons.photo, color: Colors.white38, size: 24),
      ),
    );
  }
}

class _AspectRatioPill extends StatelessWidget {
  final String current;
  final ValueChanged<String> onChanged;

  const _AspectRatioPill({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final ratios = AppConstants.aspectRatios.keys.toList();
        final idx = ratios.indexOf(current);
        final next = ratios[(idx + 1) % ratios.length];
        onChanged(next);
      },
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        borderRadius: BorderRadius.circular(100),
        child: Text(
          current,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _HdrPill extends StatefulWidget {
  @override
  State<_HdrPill> createState() => _HdrPillState();
}

class _HdrPillState extends State<_HdrPill> {
  bool _hdr = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return GestureDetector(
      onTap: () => setState(() => _hdr = !_hdr),
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        borderRadius: BorderRadius.circular(100),
        tintColor: _hdr
            ? c.accent.withOpacity(0.2)
            : c.cameraOverlay,
        border: Border.all(
          color: _hdr
              ? c.accent.withOpacity(0.5)
              : Colors.white.withOpacity(0.15),
          width: 1,
        ),
        child: Text(
          'HDR',
          style: TextStyle(
            color: _hdr ? AppColors.accent : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TimerButton extends StatelessWidget {
  final int current;
  final VoidCallback onTap;

  const _TimerButton({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CameraControlButton(
      icon: Icons.timer_outlined,
      onTap: onTap,
      isActive: current > 0,
      label: current > 0 ? '${current}s' : 'Timer',
    );
  }
}

class _ExposureButton extends StatelessWidget {
  final double value;
  final VoidCallback onTap;

  const _ExposureButton({required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CameraControlButton(
      icon: Icons.exposure_rounded,
      onTap: onTap,
      isActive: value != 0,
      label: value == 0
          ? 'EV'
          : (value > 0
                ? '+${value.toStringAsFixed(1)}'
                : value.toStringAsFixed(1)),
    );
  }
}

class _TimerPickerSheet extends StatelessWidget {
  final int current;
  final ValueChanged<int> onSelected;

  const _TimerPickerSheet({required this.current, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Timer',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: AppConstants.timerOptions.map((s) {
              final isSelected = s == current;
              return GestureDetector(
                onTap: () => onSelected(s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.accent : AppColors.bgElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected ? AppColors.accent : AppColors.border,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      s == 0 ? 'Off' : '${s}s',
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.textOnAccent
                            : AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ExposureSheet extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const _ExposureSheet({required this.value, required this.onChanged});

  @override
  State<_ExposureSheet> createState() => _ExposureSheetState();
}

class _ExposureSheetState extends State<_ExposureSheet> {
  late double _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Exposure',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _value > 0
                    ? '+${_value.toStringAsFixed(1)}'
                    : _value.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Slider(
            value: _value,
            min: -2.0,
            max: 2.0,
            divisions: 40,
            onChanged: (v) {
              setState(() => _value = v);
              widget.onChanged(v);
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '-2.0',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              Text(
                '0',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              Text(
                '+2.0',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

