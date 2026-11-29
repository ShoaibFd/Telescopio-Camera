import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'ads_service.dart';

/// Opt-in wrapper around a rewarded ad.
///
/// AdMob policy requires rewarded ads to be the user's own choice: they need
/// to know a video is coming and what they get for it. This helper shows that
/// confirmation first and only hands over to [AdsService.showRewarded] when
/// the user agrees.
///
/// Returns `true` when the user opted in AND earned the reward. It returns
/// `false` on skip, on a missing ad and on any failure - callers must treat
/// that as "just carry on", never as an error.
Future<bool> showRewardedWithConsent(
  BuildContext context, {
  required String title,
  required String message,
  String watchLabel = 'Watch video',
  String skipLabel = 'Not now',
}) async {
  if (!AdsService.isSupportedPlatform) return false;
  if (!AdsService.instance.isInitialized) return false;

  final optedIn = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.bgCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.play_circle_outline_rounded,
              color: AppColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          height: 1.5,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            skipLabel,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.textOnAccent,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            watchLabel,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );

  if (optedIn != true || !context.mounted) return false;

  try {
    return await AdsService.instance.showRewarded();
  } catch (e) {
    debugPrint('AdMob: rewarded flow failed. $e');
    return false;
  }
}
