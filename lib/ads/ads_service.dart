import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_key.dart';

/// Google AdMob.
///
/// Ads are wired up for Android only, so every public entry point short
/// circuits on any other platform. Screens can therefore call the service
/// unconditionally without a platform check of their own.
class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  // ---------------------------------------------------------------------------
  // Frequency capping
  // ---------------------------------------------------------------------------

  /// Hard floor between two interstitials.
  static const Duration minCooldown = Duration(seconds: 60);

  /// Hard ceiling, so the actual gap is a random 60..90s. Randomising hides
  /// the cadence from users and matches the pacing guidance in AdMob policy.
  static const Duration maxCooldown = Duration(seconds: 90);

  /// No interstitial at all during the first minute after a cold start, so the
  /// user is never greeted by an ad instead of the app.
  static const Duration _sessionGracePeriod = Duration(seconds: 60);

  /// How long an ad is allowed to take to load before we give up on it.
  static const Duration _loadTimeout = Duration(seconds: 10);

  /// Safety net for the full screen callbacks. If neither dismissal nor
  /// failure is reported (the user backgrounded the app, for example) the
  /// future still resolves so no caller is left waiting forever.
  static const Duration _dismissTimeout = Duration(seconds: 90);

  static final Random _random = Random();
  static final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0);

  bool _isInitialized = false;
  bool _fullScreenShowing = false;

  DateTime? _appStartTime;
  DateTime? _cooldownUntil;

  InterstitialAd? _interstitial;
  Completer<InterstitialAd?>? _interstitialLoad;

  RewardedAd? _rewarded;
  Completer<RewardedAd?>? _rewardedLoad;

  /// Ads are integrated for Android only in this project.
  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isInitialized => _isInitialized;

  /// True while a full screen ad owns the display, or during the 60..90s gap.
  bool get isCoolingDown => DateTime.now().isBefore(_cooldownUntil ?? _epoch);

  int get cooldownSecondsLeft {
    final until = _cooldownUntil;
    if (until == null) return 0;
    final left = until.difference(DateTime.now()).inSeconds;
    return left <= 0 ? 0 : left;
  }

  // ---------------------------------------------------------------------------
  // Startup
  // ---------------------------------------------------------------------------

  /// Called once from `main()` before `runApp`.
  ///
  /// Kicks off SDK initialisation and immediately starts warming an
  /// interstitial and a rewarded ad so the first request never has to wait.
  Future<void> initialize() async {
    if (_isInitialized || !isSupportedPlatform) return;

    debugPrint(AdsKey.describe());

    try {
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          // Content suitability. Camera apps are family facing by default, so
          // only G / PG class creatives are eligible. ageRestrictedTreatment
          // replaces the old child-directed / under-age flags.
          maxAdContentRating: MaxAdContentRating.g,
          ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
        ),
      );
      _isInitialized = true;
      _appStartTime = DateTime.now();
    } catch (e) {
      debugPrint('AdMob: SDK failed to initialise, ads stay off. $e');
      return;
    }

    unawaited(_ensureInterstitial());
    unawaited(_ensureRewarded());
  }

  // ---------------------------------------------------------------------------
  // Interstitial
  // ---------------------------------------------------------------------------

  /// Shows an interstitial if the cooldown allows it.
  ///
  /// The returned future completes once the ad has been dismissed or has
  /// failed to show - not when `show()` is called - so callers can safely
  /// chain a navigation onto it.
  ///
  /// Returns `true` only when an ad was genuinely put in front of the user.
  Future<bool> showInterstitial() async {
    if (!_isInitialized || _fullScreenShowing || isCoolingDown) return false;

    final startedAt = _appStartTime;
    if (startedAt != null &&
        DateTime.now().difference(startedAt) < _sessionGracePeriod) {
      return false;
    }

    final ad = _interstitial ?? await _ensureInterstitial();
    if (ad == null) {
      // Nothing to show, but the attempt still starts the clock so a burst of
      // failed taps cannot hammer the ad server.
      _beginCooldown();
      return false;
    }

    _interstitial = null;
    _beginCooldown();
    _fullScreenShowing = true;

    final shown = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (dismissed) {
        dismissed.dispose();
        _fullScreenShowing = false;
        unawaited(_ensureInterstitial());
        _complete(shown, true);
      },
      onAdFailedToShowFullScreenContent: (failed, error) {
        debugPrint('AdMob: interstitial could not be shown. ${error.message}');
        failed.dispose();
        _fullScreenShowing = false;
        unawaited(_ensureInterstitial());
        _complete(shown, false);
      },
      onAdImpression: (_) => debugPrint('AdMob: interstitial impression.'),
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('AdMob: interstitial show() threw. $e');
      _fullScreenShowing = false;
      unawaited(_ensureInterstitial());
      _complete(shown, false);
    }

    return shown.future.timeout(_dismissTimeout, onTimeout: () {
      // The callbacks never came back. Drop the UI lock rather than let the
      // app stay wedged behind an ad nobody can see any more.
      _fullScreenShowing = false;
      unawaited(_ensureInterstitial());
      return false;
    });
  }

  /// "Show the ad if there is one, then carry on" - the pattern every main
  /// navigation button uses.
  ///
  /// [onDone] always runs exactly once, whether an ad was shown, skipped
  /// during cooldown or failed entirely, so a tap can never be swallowed.
  Future<void> showInterstitialThen(VoidCallback onDone) async {
    try {
      await showInterstitial();
    } catch (e) {
      debugPrint('AdMob: interstitial wrapper failed. $e');
    }
    onDone();
  }

  // ---------------------------------------------------------------------------
  // Rewarded
  // ---------------------------------------------------------------------------

  /// Shows a rewarded ad.
  ///
  /// Like [showInterstitial], the future resolves after the ad is dismissed,
  /// and reports whether the user actually earned the reward.
  Future<bool> showRewarded() async {
    if (!_isInitialized || _fullScreenShowing) return false;

    final ad = _rewarded ?? await _ensureRewarded();
    if (ad == null) return false;

    _rewarded = null;
    _fullScreenShowing = true;

    var earned = false;
    final finished = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (dismissed) {
        dismissed.dispose();
        _fullScreenShowing = false;
        unawaited(_ensureRewarded());
        _complete(finished, earned);
      },
      onAdFailedToShowFullScreenContent: (failed, error) {
        debugPrint('AdMob: rewarded could not be shown. ${error.message}');
        failed.dispose();
        _fullScreenShowing = false;
        unawaited(_ensureRewarded());
        _complete(finished, false);
      },
      onAdImpression: (_) => debugPrint('AdMob: rewarded impression.'),
    );

    try {
      await ad.show(
        onUserEarnedReward: (_, reward) {
          earned = true;
          debugPrint('AdMob: reward earned ${reward.amount} ${reward.type}');
        },
      );
    } catch (e) {
      debugPrint('AdMob: rewarded show() threw. $e');
      _fullScreenShowing = false;
      unawaited(_ensureRewarded());
      _complete(finished, false);
    }

    return finished.future.timeout(_dismissTimeout, onTimeout: () {
      _fullScreenShowing = false;
      unawaited(_ensureRewarded());
      return false;
    });
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<InterstitialAd?> _ensureInterstitial() {
    final cached = _interstitial;
    if (cached != null) return Future<InterstitialAd?>.value(cached);

    final inFlight = _interstitialLoad;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<InterstitialAd?>();
    _interstitialLoad = completer;

    InterstitialAd.load(
      adUnitId: AdsKey.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _interstitialLoad = null;
          _complete(completer, ad);
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdMob: interstitial failed to load. ${error.message}');
          _interstitialLoad = null;
          _complete(completer, null);
        },
      ),
    );

    return completer.future.timeout(_loadTimeout, onTimeout: () {
      _interstitialLoad = null;
      return null;
    });
  }

  Future<RewardedAd?> _ensureRewarded() {
    final cached = _rewarded;
    if (cached != null) return Future<RewardedAd?>.value(cached);

    final inFlight = _rewardedLoad;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<RewardedAd?>();
    _rewardedLoad = completer;

    RewardedAd.load(
      adUnitId: AdsKey.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _rewardedLoad = null;
          _complete(completer, ad);
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdMob: rewarded failed to load. ${error.message}');
          _rewardedLoad = null;
          _complete(completer, null);
        },
      ),
    );

    return completer.future.timeout(_loadTimeout, onTimeout: () {
      _rewardedLoad = null;
      return null;
    });
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  void _beginCooldown() {
    final spanSeconds = maxCooldown.inSeconds - minCooldown.inSeconds + 1;
    final seconds = minCooldown.inSeconds + _random.nextInt(spanSeconds);
    _cooldownUntil = DateTime.now().add(Duration(seconds: seconds));
  }

  static void _complete<T>(Completer<T> completer, T value) {
    if (!completer.isCompleted) completer.complete(value);
  }
}
