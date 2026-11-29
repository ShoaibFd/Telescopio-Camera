
class AdsKey {
  AdsKey._();

  static const bool isTesting = true;

  static const String androidAppId = 'ca-app-pub-2536886525482339~5005454559';

  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static const String _liveBanner = 'ca-app-pub-2536886525482339/6685367733';
  static const String _liveInterstitial =
      'ca-app-pub-2536886525482339/7687458213';
  static const String _liveRewarded = 'ca-app-pub-2536886525482339/9882376713';

  static String get bannerAdUnitId => isTesting ? _testBanner : _liveBanner;

  static String get interstitialAdUnitId =>
      isTesting ? _testInterstitial : _liveInterstitial;

  static String get rewardedAdUnitId => isTesting ? _testRewarded : _liveRewarded;

  static String describe() =>
      'Ads [${isTesting ? 'TEST' : 'LIVE'}] '
      'app=$androidAppId '
      'banner=$bannerAdUnitId '
      'interstitial=$interstitialAdUnitId '
      'rewarded=$rewardedAdUnitId';
}
