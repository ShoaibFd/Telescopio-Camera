// lib/features/settings/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../ads/ads_service.dart';
import '../../../ads/banner_ad.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_providers.dart';
import '../../../shared/widgets/app_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Map<Permission, PermissionStatus> _permissions = {};

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final statuses = await [
      Permission.camera,
      Permission.storage,
      Permission.microphone,
    ].request();
    setState(() => _permissions = statuses);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final themeNotifier = ref.watch(themeProvider.notifier);
    final isDark = themeNotifier.isDark;
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: colors.bgPrimary,
      // Banner docked above the system navigation bar on every screen.
      bottomNavigationBar: const BottomBannerAd(),
      appBar: AppBar(
        backgroundColor: colors.bgSecondary,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: colors.border),
        ),
      ),
      body: ListView(
        children: [
          // ── Appearance ────────────────────────────────────────────────
          const SectionHeader(title: 'Appearance'),
          _SettingsCard(
            children: [
              SettingsTile(
                title: 'App Theme',
                subtitle: isDark ? 'Dark mode' : 'Light mode',
                icon:
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                iconColor: isDark ? const Color(0xFF7C5CFF) : colors.warning,
                trailing: Switch(
                  value: isDark,
                  onChanged: (_) => ref.read(themeProvider.notifier).toggle(),
                ),
                showDivider: false,
              ),
            ],
          ),

          // ── Camera ───────────────────────────────────────────────────
          const SectionHeader(title: 'Camera'),
          _SettingsCard(
            children: [
              SettingsTile(
                title: 'Image Quality',
                subtitle: settings.imageQuality,
                icon: Icons.hd_rounded,
                iconColor: colors.accent,
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
                onTap: () => _showQualityPicker(
                  context,
                  settings.imageQuality,
                  settingsNotifier,
                ),
              ),
              SettingsTile(
                title: 'Grid Overlay',
                subtitle: 'Show 3×3 rule-of-thirds grid',
                icon: Icons.grid_on_rounded,
                trailing: Switch(
                  value: settings.gridOverlay,
                  onChanged: (_) => settingsNotifier.toggleGridOverlay(),
                ),
              ),
              SettingsTile(
                title: 'Watermark',
                subtitle: 'Add "Telescopio Camera" to images',
                icon: Icons.copyright_rounded,
                trailing: Switch(
                  value: settings.watermarkEnabled,
                  onChanged: (_) => settingsNotifier.toggleWatermark(),
                ),
                showDivider: false,
              ),
            ],
          ),

          // ── Storage ──────────────────────────────────────────────────
          const SectionHeader(title: 'Storage'),
          _SettingsCard(
            children: [
              SettingsTile(
                title: 'Save Location',
                subtitle: 'Documents/TelescopioCamera/',
                icon: Icons.folder_rounded,
                iconColor: colors.warning,
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
                onTap: () {},
                showDivider: false,
              ),
            ],
          ),

          // ── Permissions ──────────────────────────────────────────────
          const SectionHeader(title: 'Permissions'),
          _SettingsCard(
            children: [
              _PermissionTile(
                title: 'Camera',
                icon: Icons.camera_alt_rounded,
                status: _permissions[Permission.camera],
                onRequest: () async {
                  await Permission.camera.request();
                  _checkPermissions();
                },
              ),
              _PermissionTile(
                title: 'Microphone',
                icon: Icons.mic_rounded,
                status: _permissions[Permission.microphone],
                onRequest: () async {
                  await Permission.microphone.request();
                  _checkPermissions();
                },
              ),
              _PermissionTile(
                title: 'Storage',
                icon: Icons.storage_rounded,
                status: _permissions[Permission.storage],
                onRequest: () async {
                  await Permission.storage.request();
                  _checkPermissions();
                },
                showDivider: false,
              ),
            ],
          ),

          // ── About ─────────────────────────────────────────────────────
          const SectionHeader(title: 'About'),
          _SettingsCard(
            children: [
              SettingsTile(
                title: 'App Version',
                subtitle: AppConstants.appVersion,
                icon: Icons.info_rounded,
                iconColor: colors.success,
              ),
              SettingsTile(
                title: 'Open Source Licenses',
                icon: Icons.code_rounded,
                iconColor: const Color(0xFF7C5CFF),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
                onTap: () {
                  // Captured before the await so the navigation still fires
                  // even if this screen went away behind the ad.
                  final nav = Navigator.of(context);
                  AdsService.instance.showInterstitialThen(
                    () => showLicensePage(context: nav.context),
                  );
                },
              ),
              SettingsTile(
                title: 'Privacy Policy',
                icon: Icons.privacy_tip_rounded,
                iconColor: colors.accent,
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
                onTap: () {},
                showDivider: false,
              ),
            ],
          ),

          const SizedBox(height: 40),

          // App branding footer
          Center(
            child: Column(
              children: [
                const TelescopioLogo(size: 48, showGlow: false),
                const SizedBox(height: 12),
                Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'v${AppConstants.appVersion} · Made with ♥',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  void _showQualityPicker(
    BuildContext context,
    String current,
    AppSettingsNotifier notifier,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.of(context).bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        final c = AppColors.of(context);
        // Modal bottom sheets run to the very bottom edge of the screen on
        // purpose (see ModalBottomSheet.useSafeArea), so the content claims
        // the navigation inset itself - otherwise the last quality row ends
        // up under the nav buttons.
        return SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Image Quality',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Higher quality uses more storage space.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ...AppConstants.imageQualityOptions.keys.map((quality) {
                final isSelected = quality == current;
                return GestureDetector(
                  onTap: () {
                    notifier.setImageQuality(quality);
                    Navigator.pop(context);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isSelected ? c.accent.withOpacity(0.1) : c.bgElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? c.accent : c.border,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                quality,
                                style: TextStyle(
                                  color: isSelected ? c.accent : c.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _qualityDescription(quality),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.accent,
                            size: 22,
                          ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        ));
      },
    );
  }

  String _qualityDescription(String quality) {
    switch (quality) {
      case 'High':
        return 'Maximum resolution • ~8 MB per photo';
      case 'Medium':
        return 'Balanced quality & size • ~3 MB per photo';
      case 'Low':
        return 'Smaller file size • ~1 MB per photo';
      default:
        return '';
    }
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Column(children: children),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final PermissionStatus? status;
  final VoidCallback onRequest;
  final bool showDivider;

  const _PermissionTile({
    required this.title,
    required this.icon,
    required this.status,
    required this.onRequest,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final granted = status?.isGranted ?? false;
    final color = granted ? c.success : c.error;

    return SettingsTile(
      title: title,
      subtitle: granted ? 'Granted' : 'Not granted',
      icon: icon,
      iconColor: color,
      showDivider: showDivider,
      trailing: granted
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: c.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(100),
              ),
              child: const Text(
                'Granted',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          : GestureDetector(
              onTap: onRequest,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: const Text(
                  'Allow',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
    );
  }
}
