// ignore_for_file: use_null_aware_elements, deprecated_member_use

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:telescopio_camera/core/theme/app_theme.dart';

class GlassContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final Border? border;

  const GlassContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.blurSigma = 12,
    this.tintColor,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(20);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          width: width,
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            color: tintColor ?? context.colors.cameraOverlay,
            borderRadius: radius,
            border: border ??
                Border.all(
                  color: context.colors.textPrimary.withOpacity(0.1),
                  width: 1,
                ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class AccentButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final double? width;
  final double? height;
  final IconData? icon;
  final bool isLoading;

  const AccentButton({
    super.key,
    required this.label,
    required this.onTap,
    this.width,
    this.height,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height ?? 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: context.colors.accent,
          foregroundColor: context.colors.accentDim,
          disabledBackgroundColor: context.colors.accent.withOpacity(0.3),
          disabledForegroundColor: context.colors.accentDim,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: context.colors.textOnAccent),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: context.colors.textOnAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final double? width;

  const OutlineButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: context.colors.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: context.colors.textSecondary),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TelescopioLogo extends StatelessWidget {
  final double size;
  final bool showGlow;

  const TelescopioLogo({
    super.key,
    this.size = 80,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    final glowSize = size * 1.5;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showGlow)
            Container(
              width: glowSize,
              height: glowSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.colors.accent.withOpacity(0.15),
                    context.colors.accent.withOpacity(0.05),
                    Colors.transparent,
                  ],
                  stops: const [0.3, 0.6, 1.0],
                ),
              ),
            ),
          CustomPaint(
            size: Size(size, size),
            painter: _TelescopioPainter(
              accentColor: context.colors.accent,
              glowColor: context.colors.accent.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _TelescopioPainter extends CustomPainter {
  final Color accentColor;
  final Color glowColor;

  _TelescopioPainter({required this.accentColor, required this.glowColor});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = size.width / 80;

    final bodyPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * scale
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = accentColor.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    // Tripod legs
    final path = Path()
      ..moveTo(cx, cy + 8 * scale)
      ..lineTo(cx - 18 * scale, cy + 28 * scale);
    canvas.drawPath(path, bodyPaint..color = accentColor.withOpacity(0.6));
    final path2 = Path()
      ..moveTo(cx, cy + 8 * scale)
      ..lineTo(cx + 18 * scale, cy + 28 * scale);
    canvas.drawPath(path2, bodyPaint..color = accentColor.withOpacity(0.6));

    // Tube body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - 2 * scale),
          width: 32 * scale,
          height: 14 * scale,
        ),
        Radius.circular(7 * scale),
      ),
      bodyPaint..color = accentColor,
    );

    // Tube fill
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - 2 * scale),
          width: 30 * scale,
          height: 12 * scale,
        ),
        Radius.circular(6 * scale),
      ),
      fillPaint,
    );

    // Lens
    canvas.drawCircle(
      Offset(cx - 16 * scale, cy - 2 * scale),
      4 * scale,
      Paint()
        ..color = accentColor.withOpacity(0.8)
        ..style = PaintingStyle.fill,
    );

    // Lens glow
    canvas.drawCircle(
      Offset(cx - 16 * scale, cy - 2 * scale),
      3 * scale,
      Paint()
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Eyepiece
    canvas.drawCircle(
      Offset(cx + 16 * scale, cy - 2 * scale),
      3 * scale,
      bodyPaint..color = accentColor.withOpacity(0.6),
    );
  }

  @override
  bool shouldRepaint(_TelescopioPainter old) =>
      old.accentColor != accentColor || old.glowColor != glowColor;
}

class SettingsTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  const SettingsTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.iconColor,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color:
                        (iconColor ?? context.colors.accent).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? context.colors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle!,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Divider(
                  height: 1,
                  color: context.colors.divider,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;

  const SectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: context.colors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
                height: 1, color: context.colors.accent.withOpacity(0.2)),
          ),
        ],
      ),
    );
  }
}

class CaptureButton extends StatefulWidget {
  final VoidCallback onTap;
  final GestureLongPressStartCallback? onLongPressStart;
  final GestureLongPressEndCallback? onLongPressEnd;
  final bool isRecording;

  const CaptureButton({
    super.key,
    required this.onTap,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.isRecording = false,
  });

  @override
  State<CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<CaptureButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.92,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      onLongPressStart: widget.onLongPressStart,
      onLongPressEnd: widget.onLongPressEnd,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.captureButtonBorder, width: 4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: widget.isRecording
                    ? context.colors.error
                    : AppColors.captureButton,
                borderRadius: BorderRadius.circular(
                  widget.isRecording ? 10 : 35,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CameraControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;
  final String? label;
  final Color? activeColor;

  const CameraControlButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.isActive = false,
    this.label,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isActive ? (activeColor ?? context.colors.accent) : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassContainer(
            padding: const EdgeInsets.all(12),
            borderRadius: BorderRadius.circular(16),
            tintColor: isActive
                ? (activeColor ?? context.colors.accent).withOpacity(0.2)
                : context.colors.cameraOverlay,
            border: Border.all(
              color: isActive
                  ? (activeColor ?? context.colors.accent).withOpacity(0.5)
                  : Colors.white.withOpacity(0.15),
              width: 1,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          if (label != null) ...[
            const SizedBox(height: 4),
            Text(
              label!,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LoadingOverlay extends StatelessWidget {
  final String? message;

  const LoadingOverlay({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.bgPrimary.withOpacity(0.85),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(context.colors.accent),
            ),
            if (message != null) ...[
              const SizedBox(height: 20),
              Text(
                message!,
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
