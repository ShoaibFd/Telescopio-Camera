// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:telescopio_camera/ads/ads_service.dart';
import 'package:telescopio_camera/ads/banner_ad.dart';
import 'package:telescopio_camera/core/constants/app_constants.dart';
import 'package:telescopio_camera/core/theme/app_theme.dart';
import 'package:telescopio_camera/core/utils/app_router.dart';
import 'package:telescopio_camera/shared/widgets/app_widgets.dart';

// ---------------------------------------------------------------------------
// Sample recent-capture data model
// ---------------------------------------------------------------------------
class _Capture {
  final String name;
  final String meta;
  final bool isVideo;
  const _Capture({
    required this.name,
    required this.meta,
    required this.isVideo,
  });
}

const _recentCaptures = [
  _Capture(
      name: 'Moon_DSO_20250628.jpg',
      meta: 'Yesterday · 4.2 MB',
      isVideo: false),
  _Capture(
      name: 'Saturn_timelapse.mp4',
      meta: '2 days ago · 38.7 MB',
      isVideo: true),
  _Capture(
      name: 'Andromeda_edited.png',
      meta: '3 days ago · 7.1 MB',
      isVideo: false),
];

// ---------------------------------------------------------------------------
// HomeScreen
// ---------------------------------------------------------------------------
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2800),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  /// Opens [route], showing an interstitial first when the 60..90s cooldown
  /// allows it. The navigator state is captured before the `await` so the
  /// navigation still works if this screen is disposed while an ad is up.
  void _goWithAd(String route) {
    final nav = Navigator.of(context);
    AdsService.instance.showInterstitialThen(() => nav.pushNamed(route));
  }

  Future<void> _pickAndEdit() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    final nav = Navigator.of(context);
    AdsService.instance.showInterstitialThen(
      () => nav.pushNamed(AppRouter.editor, arguments: picked.path),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: colors.bgPrimary,
      // Banner docked to the bottom of every screen. BottomBannerAd handles the
      // system navigation inset itself, so it never lands under the nav bar.
      bottomNavigationBar: const BottomBannerAd(),
      body: Stack(
        children: [
          // Starfield
          CustomPaint(size: size, painter: _HomeStarPainter()),

          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _TopBar(colors: colors),

                      const SizedBox(height: 50),

                      _LogoHero(pulseAnim: _pulseAnim),

                      const SizedBox(height: 20),

                      _SectionLabel('Quick actions', colors: colors),
                      const SizedBox(height: 10),

                      _CameraCard(
                        onTap: () => _goWithAd(AppRouter.camera),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: _SecondaryCard(
                              icon: Icons.tune_rounded,
                              iconColor: const Color(0xFF22C55E),
                              iconBg: const Color(0x1A22C55E),
                              label: 'Settings',
                              sublabel: 'Pro controls',
                              onTap: () => _goWithAd(AppRouter.settings),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SecondaryCard(
                              icon: Icons.edit_rounded,
                              iconColor: const Color(0xFF9B5BFF),
                              iconBg: const Color(0x1A9B5BFF),
                              label: 'Edit photo',
                              sublabel: 'Open editor',
                              onTap: _pickAndEdit,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _SecondaryCard(
                        icon: Icons.photo_library_outlined,
                        iconColor: const Color(0xFF5B8EFF),
                        iconBg: const Color(0x1A5B8EFF),
                        label: 'Gallery',
                        sublabel: '260 captures',
                        onTap: () => _goWithAd(AppRouter.gallery),
                      ),

                      const SizedBox(height: 10),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top bar
// ---------------------------------------------------------------------------
class _TopBar extends StatelessWidget {
  final dynamic colors;
  const _TopBar({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appName,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              AppConstants.appTagline,
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            final nav = Navigator.of(context);
            AdsService.instance.showInterstitialThen(
              () => nav.pushNamed(AppRouter.settings),
            );
          },
          child: GlassContainer(
            padding: const EdgeInsets.all(10),
            borderRadius: BorderRadius.circular(14),
            child: Icon(
              Icons.settings_outlined,
              color: colors.textSecondary,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Logo hero
// ---------------------------------------------------------------------------
class _LogoHero extends StatelessWidget {
  final Animation<double> pulseAnim;
  const _LogoHero({required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ScaleTransition(
        scale: pulseAnim,
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.accent.withOpacity(0.35),
                  width: 1.5,
                ),
                color: AppColors.accent.withOpacity(0.07),
              ),
              child: Center(
                child: TelescopioLogo(size: 52, showGlow: true),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap camera to start',
              style: TextStyle(
                color: AppColors.textPrimary.withOpacity(0.3),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stats strip
// ---------------------------------------------------------------------------
class _StatsStrip extends StatelessWidget {
  const _StatsStrip();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        _StatCard(value: '248', label: 'Photos', colors: colors),
        const SizedBox(width: 8),
        _StatCard(value: '12', label: 'Videos', colors: colors),
        const SizedBox(width: 8),
        _StatCard(value: '5', label: 'Edited', colors: colors),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final dynamic colors;

  const _StatCard({
    required this.value,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.textPrimary.withOpacity(0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.textPrimary.withOpacity(0.07),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section label
// ---------------------------------------------------------------------------
class _SectionLabel extends StatelessWidget {
  final String text;
  final dynamic colors;

  const _SectionLabel(this.text, {required this.colors});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: colors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Camera primary card
// ---------------------------------------------------------------------------
class _CameraCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CameraCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF5B8EFF), Color(0xFF3A5FCC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.camera_enhance_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Open Camera',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Capture photos & long-exposure video',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.5),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Secondary action card (glass style)
// ---------------------------------------------------------------------------
class _SecondaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  const _SecondaryCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    sublabel,
                    style: TextStyle(
                      color: AppColors.textPrimary.withOpacity(0.4),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recent capture row
// ---------------------------------------------------------------------------
class _RecentCaptureRow extends StatelessWidget {
  final _Capture capture;
  final bool showDivider;

  const _RecentCaptureRow({
    required this.capture,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor =
        capture.isVideo ? const Color(0xFF22C55E) : const Color(0xFF5B8EFF);
    final badgeBg =
        capture.isVideo ? const Color(0x1A22C55E) : const Color(0x1A5B8EFF);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(
                  color: Colors.white.withOpacity(0.06),
                  width: 0.5,
                ),
              )
            : null,
      ),
      child: Row(
        children: [
          // Thumbnail placeholder
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withOpacity(0.08),
                width: 0.5,
              ),
            ),
            child: Icon(
              capture.isVideo ? Icons.videocam_outlined : Icons.image_outlined,
              color: Colors.white.withOpacity(0.2),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  capture.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  capture.meta,
                  style: TextStyle(
                    color: AppColors.textPrimary.withOpacity(0.35),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              capture.isVideo ? 'Video' : 'Photo',
              style: TextStyle(
                color: badgeColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Star painter (unchanged logic, trimmed slightly)
// ---------------------------------------------------------------------------
class _HomeStarPainter extends CustomPainter {
  static final List<_HomeStar> _stars = List.generate(
    70,
    (i) => _HomeStar(
      x: (i * 131.7) % 1.0,
      y: (i * 89.3) % 1.0,
      radius: i % 4 == 0 ? 1.2 : (i % 3 == 0 ? 0.7 : 0.45),
      opacity: 0.12 + (i % 6) * 0.035,
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    for (final star in _stars) {
      final paint = Paint()
        ..color = AppColors.textPrimary.withOpacity(star.opacity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HomeStarPainter oldDelegate) => false;
}

class _HomeStar {
  final double x;
  final double y;
  final double radius;
  final double opacity;

  const _HomeStar({
    required this.x,
    required this.y,
    required this.radius,
    required this.opacity,
  });
}
