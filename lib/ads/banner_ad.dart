import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_key.dart';
import 'ads_service.dart';

/// A 320x50 banner docked to the bottom of a screen.
///
/// Three things this widget takes care of so callers do not have to:
///
///  * The creative only takes up space once it is actually loaded, so an
///    unloaded or failed slot never paints an empty strip or causes a layout
///    jump when the creative arrives.
///  * The bottom-only [SafeArea] is ALWAYS applied, loaded or not. It is what
///    lifts the banner - and everything stacked above it - clear of the Android
///    navigation bar / gesture pill. Skipping it while the ad loads would let
///    the screen's content slide under the nav buttons, which matters
///    especially inside `Scaffold.bottomNavigationBar`, because the Scaffold
///    strips the body's bottom padding whenever that slot is non-null.
///  * It re-requests edge-to-edge system UI on init. Screens such as the
///    camera and the photo viewer run in `immersiveSticky`, which hides the
///    navigation bar and makes the bottom inset read zero - a banner mounted
///    under that mode would sit flush with the screen edge and the buttons
///    would reappear ON TOP of it.
class BottomBannerAd extends StatefulWidget {
  const BottomBannerAd({
    super.key,
    this.height = 50,
    this.backgroundColor,
  });

  /// Height of the creative itself. The safe-area inset is added on top of it.
  final double height;

  /// Optional backing colour for the strip. Leave null on screens whose
  /// background should show through, set it to black on the immersive ones.
  final Color? backgroundColor;

  @override
  State<BottomBannerAd> createState() => _BottomBannerAdState();
}

class _BottomBannerAdState extends State<BottomBannerAd> {
  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // Self-heal the system UI mode. `immersiveSticky` (used by the splash,
    // the viewfinder and the photo viewer) HIDES the navigation bar, which
    // zeroes MediaQuery.padding.bottom - so the SafeArea below would add
    // nothing and the ad would sit flush with the screen edge, under the
    // buttons that reappear as an overlay on the next swipe. Asking for
    // edge-to-edge makes every screen that shows a banner report its
    // navigation inset again. It is idempotent, so this costs one platform
    // message per banner screen and cannot fight a screen that has no banner.
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

    if (AdsService.isSupportedPlatform) _load();
  }

  void _load() {
    final banner = BannerAd(
      adUnitId: AdsKey.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          // A failed banner is not an error worth surfacing to the user: the
          // creative simply stays collapsed. The slot keeps the navigation
          // inset either way, so nothing can slide under the nav buttons.
          debugPrint('AdMob: banner failed to load. ${error.message}');
          ad.dispose();
          if (mounted) setState(() => _loaded = false);
        },
        onAdOpened: (_) {},
        onAdClosed: (_) {},
        onAdImpression: (_) => debugPrint('AdMob: banner impression.'),
      ),
    );

    _banner = banner;
    unawaited(banner.load());
  }

  @override
  void dispose() {
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _banner;
    final bool showAd = _loaded && ad != null;

    // The SafeArea wraps the slot unconditionally, so the navigation inset is
    // reserved even while the ad loads (height 0) or after it fails. Only the
    // creative has a height; nothing here can ever grow past it - an earlier
    // version used `Container(alignment: center)` with no height, and Align
    // expands to fill the maximum its parent allows, which inside
    // Scaffold.bottomNavigationBar is close to the full display.
    //
    // SafeArea is idempotent: where an ancestor has already consumed the
    // inset (onboarding, photo viewer, editor toolbar) it adds nothing, so
    // the banner is never double padded.
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        height: showAd ? widget.height : 0,
        color: widget.backgroundColor,
        alignment: Alignment.center,
        child: showAd ? AdWidget(ad: ad) : null,
      ),
    );
  }
}
