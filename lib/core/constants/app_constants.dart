// lib/core/constants/app_constants.dart

class AppConstants {
  AppConstants._();

  static const String appName = 'Telescopio Camera';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Capture the Universe';

  // Storage Keys
  static const String onboardingKey = 'onboarding_complete';
  static const String themeKey = 'app_theme';
  static const String imageQualityKey = 'image_quality';
  static const String saveLocationKey = 'save_location';
  static const String watermarkKey = 'watermark_enabled';
  static const String gridOverlayKey = 'grid_overlay';
  static const String timerKey = 'capture_timer';

  // Camera Settings
  static const double minZoom = 1.0;
  static const double maxZoom = 8.0;
  static const double defaultZoom = 1.0;

  // Timer Options (seconds)
  static const List<int> timerOptions = [0, 3, 5, 10];

  // Aspect Ratios
  static const Map<String, double> aspectRatios = {
    'Full': 0.0,
    '1:1': 1.0,
    '4:3': 4 / 3,
    '16:9': 16 / 9,
  };

  // Image Quality
  static const Map<String, String> imageQualityOptions = {
    'High': 'high',
    'Medium': 'medium',
    'Low': 'low',
  };

  // Animation Durations
  static const Duration splashDuration = Duration(milliseconds: 2500);
  static const Duration fastAnimation = Duration(milliseconds: 200);
  static const Duration normalAnimation = Duration(milliseconds: 350);
  static const Duration slowAnimation = Duration(milliseconds: 600);

  // Watermark
  static const String watermarkText = 'Telescopio Camera';
}
