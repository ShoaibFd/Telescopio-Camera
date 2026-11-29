// lib/core/utils/app_router.dart

import 'package:flutter/material.dart';
import 'package:telescopio_camera/features/camera/camera_screen.dart';
import 'package:telescopio_camera/features/gallery/gallery_screens.dart';
import 'package:telescopio_camera/features/home/home_screen.dart';
import 'package:telescopio_camera/features/onboardings/onboardings_screen.dart';
import 'package:telescopio_camera/features/splash/splash_screen.dart';
import '../../features/editor/editor_screen.dart';
import '../../features/preview/media_preview_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../constants/app_constants.dart';

class AppRouter {
  static const String splash = '/';
  static const String home = '/home';
  static const String onboarding = '/onboarding';
  static const String camera = '/camera';
  static const String gallery = '/gallery';
  static const String settings = '/settings';
  static const String editor = '/editor';
  static const String preview = '/preview';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(const SplashScreen(), settings);
      case home:
        return _buildRoute(const HomeScreen(), settings);
      case onboarding:
        return _buildRoute(const OnboardingScreen(), settings);
      case camera:
        return _buildRoute(const CameraScreen(), settings);
      case gallery:
        return _buildRoute(const GalleryScreen(), settings);
      case editor:
        return _buildRoute(
          EditorScreen(imagePath: settings.arguments as String),
          settings,
        );
      case AppRouter.settings:
        return _buildRoute(const SettingsScreen(), settings);
      case preview:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          MediaPreviewScreen(
            mediaPath: args?['path'] ?? '',
            isVideo: args?['isVideo'] ?? false,
          ),
          settings,
        );
      default:
        return _buildRoute(const SplashScreen(), settings);
    }
  }

  static PageRouteBuilder _buildRoute(
    Widget page,
    RouteSettings routeSettings,
  ) {
    return PageRouteBuilder(
      settings: routeSettings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOutCubic;
        final tween = Tween(
          begin: begin,
          end: end,
        ).chain(CurveTween(curve: curve));
        final fadeTween = Tween<double>(begin: 0.0, end: 1.0);
        return SlideTransition(
          position: animation.drive(tween),
          child: FadeTransition(
            opacity: animation.drive(fadeTween),
            child: child,
          ),
        );
      },
      transitionDuration: AppConstants.normalAnimation,
    );
  }
}
