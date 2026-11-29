// lib/core/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppColors {
  AppColors._();

  // Primary Palette - Deep space dark theme
  static const Color bgPrimary = Color(0xFF080C10);
  static const Color bgSecondary = Color(0xFF0F1520);
  static const Color bgCard = Color(0xFF141C28);
  static const Color bgElevated = Color(0xFF1A2438);

  // Accent - Electric teal/cyan (telescope lens feel)
  static const Color accent = Color(0xFF00D4FF);
  static const Color accentDim = Color(0xFF0099CC);
  static const Color accentGlow = Color(0x3300D4FF);

  // Semantic Colors
  static const Color success = Color(0xFF00E5A0);
  static const Color warning = Color(0xFFFFB800);
  static const Color error = Color(0xFFFF4B6E);

  // Text Colors
  static const Color textPrimary = Color(0xFFF0F4FF);
  static const Color textSecondary = Color(0xFF8A9BB5);
  static const Color textMuted = Color(0xFF4A5D7A);
  static const Color textOnAccent = Color(0xFF080C10);

  // UI Elements
  static const Color border = Color(0xFF1E2D45);
  static const Color divider = Color(0xFF131D2E);
  static const Color overlay = Color(0x80080C10);
  static const Color shimmer = Color(0xFF1E2D45);

  // Camera UI - Semi-transparent overlays
  static const Color cameraOverlayDark = Color(0x66000000);
  static const Color cameraOverlayLight = Color(0xCCFFFFFF);
  static const Color focusRing = Color(0xFFFFD700);
  static const Color captureButton = Color(0xFFFFFFFF);
  static const Color captureButtonBorder = Color(0x40FFFFFF);

  // Light Theme Colors
  static const Color lightBgPrimary = Color(0xFFF5F7FA);
  static const Color lightBgSecondary = Color(0xFFFFFFFF);
  static const Color lightBgCard = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF0A1628);
  static const Color lightTextSecondary = Color(0xFF6B7A94);
  static const Color lightBorder = Color(0xFFE2E8F0);

  /// Returns a color set resolved for the current theme brightness.
  static AppColorsData of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? AppColorsData._dark
        : AppColorsData._light;
  }
}

class AppColorsData {
  final Color bgPrimary;
  final Color bgSecondary;
  final Color bgCard;
  final Color bgElevated;
  final Color accent;
  final Color accentDim;
  final Color accentGlow;
  final Color success;
  final Color warning;
  final Color error;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnAccent;
  final Color border;
  final Color divider;
  final Color overlay;
  final Color cameraOverlay;

  const AppColorsData._({
    required this.bgPrimary,
    required this.bgSecondary,
    required this.bgCard,
    required this.bgElevated,
    required this.accent,
    required this.accentDim,
    required this.accentGlow,
    required this.success,
    required this.warning,
    required this.error,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnAccent,
    required this.border,
    required this.divider,
    required this.overlay,
    required this.cameraOverlay,
  });

  static const _dark = AppColorsData._(
    bgPrimary: Color(0xFF080C10),
    bgSecondary: Color(0xFF0F1520),
    bgCard: Color(0xFF141C28),
    bgElevated: Color(0xFF1A2438),
    accent: Color(0xFF00D4FF),
    accentDim: Color(0xFF0099CC),
    accentGlow: Color(0x3300D4FF),
    success: Color(0xFF00E5A0),
    warning: Color(0xFFFFB800),
    error: Color(0xFFFF4B6E),
    textPrimary: Color(0xFFF0F4FF),
    textSecondary: Color(0xFF8A9BB5),
    textMuted: Color(0xFF4A5D7A),
    textOnAccent: Color(0xFF080C10),
    border: Color(0xFF1E2D45),
    divider: Color(0xFF131D2E),
    overlay: Color(0x80080C10),
    cameraOverlay: Color(0x66000000),
  );

  static const _light = AppColorsData._(
    bgPrimary: Color(0xFFF5F7FA),
    bgSecondary: Color(0xFFFFFFFF),
    bgCard: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF0F2F5),
    accent: Color(0xFF0099CC),
    accentDim: Color(0xFF00D4FF),
    accentGlow: Color(0x200099CC),
    success: Color(0xFF00C48C),
    warning: Color(0xFFFF9F00),
    error: Color(0xFFFF3B5C),
    textPrimary: Color(0xFF0A1628),
    textSecondary: Color(0xFF6B7A94),
    textMuted: Color(0xFF9CA8B8),
    textOnAccent: Color(0xFF0A1628),
    border: Color(0xFFE2E8F0),
    divider: Color(0xFFE2E8F0),
    overlay: Color(0x80FFFFFF),
    cameraOverlay: Color(0xCCFFFFFF),
  );
}

extension AppColorsContext on BuildContext {
  AppColorsData get colors => AppColors.of(this);
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bgPrimary,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          secondary: AppColors.accentDim,
          surface: AppColors.bgSecondary,
          error: AppColors.error,
          onPrimary: AppColors.textOnAccent,
          onSecondary: AppColors.textPrimary,
          onSurface: AppColors.textPrimary,
        ),
        textTheme:
            _buildTextTheme(AppColors.textPrimary, AppColors.textSecondary),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.bgCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        iconTheme:
            const IconThemeData(color: AppColors.textSecondary, size: 22),
        dividerTheme: const DividerThemeData(
          color: AppColors.divider,
          thickness: 1,
          space: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.bgSecondary,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: AppColors.textMuted,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.textMuted,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.accentGlow
                : AppColors.bgElevated,
          ),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: AppColors.accent,
          inactiveTrackColor: AppColors.bgElevated,
          thumbColor: AppColors.accent,
          overlayColor: AppColors.accentGlow,
        ),
        extensions: const [AppThemeExtension.dark],
      );

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.lightBgPrimary,
        colorScheme: const ColorScheme.light(
          primary: AppColors.accentDim,
          secondary: AppColors.accent,
          surface: AppColors.lightBgSecondary,
          error: AppColors.error,
          onPrimary: AppColors.textOnAccent,
          onSecondary: AppColors.lightTextPrimary,
          onSurface: AppColors.lightTextPrimary,
        ),
        textTheme: _buildTextTheme(
          AppColors.lightTextPrimary,
          AppColors.lightTextSecondary,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.lightBgSecondary,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
          iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.lightTextPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.lightBgCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.lightBorder, width: 1),
          ),
        ),
        extensions: const [AppThemeExtension.light],
      );

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.25,
      ),
      displaySmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.3,
      ),
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.35,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.4,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.4,
      ),
      titleLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
        height: 1.5,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: primary,
        height: 1.5,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: secondary,
        height: 1.5,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: primary,
        height: 1.6,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: secondary,
        height: 1.6,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondary,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: 0.5,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.4,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.5,
      ),
    );
  }
}

// Custom Theme Extension
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final Color cardGradientStart;
  final Color cardGradientEnd;
  final Color glowColor;
  final bool isDark;

  const AppThemeExtension({
    required this.cardGradientStart,
    required this.cardGradientEnd,
    required this.glowColor,
    required this.isDark,
  });

  static const dark = AppThemeExtension(
    cardGradientStart: AppColors.bgCard,
    cardGradientEnd: AppColors.bgElevated,
    glowColor: AppColors.accentGlow,
    isDark: true,
  );

  static const light = AppThemeExtension(
    cardGradientStart: AppColors.lightBgSecondary,
    cardGradientEnd: AppColors.lightBgPrimary,
    glowColor: Color(0x200099CC),
    isDark: false,
  );

  @override
  AppThemeExtension copyWith({
    Color? cardGradientStart,
    Color? cardGradientEnd,
    Color? glowColor,
    bool? isDark,
  }) {
    return AppThemeExtension(
      cardGradientStart: cardGradientStart ?? this.cardGradientStart,
      cardGradientEnd: cardGradientEnd ?? this.cardGradientEnd,
      glowColor: glowColor ?? this.glowColor,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppThemeExtension lerp(AppThemeExtension? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      cardGradientStart: Color.lerp(
        cardGradientStart,
        other.cardGradientStart,
        t,
      )!,
      cardGradientEnd: Color.lerp(cardGradientEnd, other.cardGradientEnd, t)!,
      glowColor: Color.lerp(glowColor, other.glowColor, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}
