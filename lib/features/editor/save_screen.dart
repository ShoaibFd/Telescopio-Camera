import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../../ads/ad_helpers.dart';
import '../../core/theme/app_theme.dart';

class SaveScreen extends StatefulWidget {
  final Uint8List imageBytes;
  const SaveScreen({super.key, required this.imageBytes});

  @override
  State<SaveScreen> createState() => _SaveScreenState();
}

class _SaveScreenState extends State<SaveScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _progressAnim;
  late Animation<double> _checkScale;
  late Animation<double> _checkOpacity;
  String _status = 'Preparing...';
  bool _success = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    _progressAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOutCubic),
    );
    _checkScale = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.85, 1.0, curve: Curves.elasticOut),
      ),
    );
    _checkOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.8, 1.0, curve: Curves.easeOut),
      ),
    );
    _animController
        .addListener(() => setState(() => _progress = _progressAnim.value));
    _doSave();
  }

  Future<void> _doSave() async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    // ── Rewarded ad on the premium export ───────────────────────────────
    // Saving an edit is this app's premium action, so it carries an opt-in
    // rewarded ad. Skipping the video is always allowed and still saves the
    // photo: an ad may add a bonus, it must never hold the user's work
    // hostage. That is also what keeps the placement inside AdMob policy.
    setState(() => _status = 'Preparing export...');
    final premium = await showRewardedWithConsent(
      context,
      title: 'Premium export',
      message:
          'Watch a short video to export this photo in premium quality - a '
          'lossless PNG at full resolution. Skip it and the standard JPEG '
          'export is saved instead.',
      watchLabel: 'Export as PNG',
      skipLabel: 'Standard JPEG',
    );
    if (!mounted) return;

    setState(() => _status = 'Saving image...');

    try {
      final dir = await getApplicationDocumentsDirectory();
      final outDir = Directory('${dir.path}/TelescopioCamera');
      if (!await outDir.exists()) await outDir.create(recursive: true);

      // The reward is a real upgrade: the editor hands us a JPEG, and the
      // premium path re-encodes it losslessly. Off the main isolate so a
      // large photo cannot stall the progress animation.
      final bytes = premium
          ? await compute(_encodePng, widget.imageBytes)
          : widget.imageBytes;
      final name =
          'EDIT_${DateTime.now().millisecondsSinceEpoch}'
          '${premium ? '.png' : '.jpg'}';
      final file = File('${outDir.path}/$name');

      await _animController.forward();
      await file.writeAsBytes(bytes);

      if (!mounted) return;
      setState(() {
        _success = true;
        _status = premium ? 'Saved in premium quality!' : 'Saved successfully!';
      });

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Save failed');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.of(context).pop(false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Animated icon ──
            AnimatedBuilder(
              animation: _animController,
              builder: (context, _) {
                return Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _success
                        ? AppColors.success.withOpacity(0.15)
                        : AppColors.accent.withOpacity(0.1),
                  ),
                  child: Center(
                    child: _success
                        ? ScaleTransition(
                            scale: _checkScale,
                            child: FadeTransition(
                              opacity: _checkOpacity,
                              child: const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.success,
                                size: 64,
                              ),
                            ),
                          )
                        : SizedBox(
                            width: 48,
                            height: 48,
                            child: CustomPaint(
                              painter: _ArcPainter(
                                progress: _progress,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                  ),
                );
              },
            ),

            const SizedBox(height: 40),

            // ── Status text ──
            Text(
              _status,
              style: TextStyle(
                color: _success ? AppColors.success : Colors.white70,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 32),

            // ── Progress bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: AnimatedBuilder(
                  animation: _progressAnim,
                  builder: (context, _) {
                    return LinearProgressIndicator(
                      value: _success ? 1.0 : _progress,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _success ? AppColors.success : AppColors.accent,
                      ),
                      minHeight: 4,
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Percentage ──
            if (!_success)
              Text(
                '${(_progress * 100).toInt()}%',
                style: const TextStyle(color: Colors.white38, fontSize: 14),
              ),

            const SizedBox(height: 40),

            // ── Subtitle ──
            Text(
              _success
                  ? 'Your edited image has been saved to the gallery'
                  : 'Please wait while we process your image',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

/// Runs on a background isolate via [compute]: decodes the editor's JPEG and
/// re-encodes it as a lossless PNG. Returns the input untouched if the image
/// cannot be decoded, so the export can never fail because of the reward.
Uint8List _encodePng(Uint8List source) {
  final decoded = img.decodeImage(source);
  if (decoded == null) return source;
  return Uint8List.fromList(img.encodePng(decoded));
}
