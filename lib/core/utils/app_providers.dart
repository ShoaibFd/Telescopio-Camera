// lib/core/utils/app_providers.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../constants/app_constants.dart';

// ─── Settings Box Provider ───────────────────────────────────────────────────
final settingsBoxProvider = Provider<Box>((ref) {
  return Hive.box('settings');
});

// ─── Theme Provider ───────────────────────────────────────────────────────────
final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  final box = ref.watch(settingsBoxProvider);
  return ThemeNotifier(box);
});

class ThemeNotifier extends StateNotifier<ThemeMode> {
  final Box _box;

  ThemeNotifier(this._box)
    : super(
        _box.get(AppConstants.themeKey, defaultValue: 'dark') == 'dark'
            ? ThemeMode.dark
            : ThemeMode.light,
      );

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _box.put(AppConstants.themeKey, state == ThemeMode.dark ? 'dark' : 'light');
  }

  bool get isDark => state == ThemeMode.dark;
}

// ─── Settings Provider ────────────────────────────────────────────────────────
final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
      final box = ref.watch(settingsBoxProvider);
      return AppSettingsNotifier(box);
    });

class AppSettings {
  final String imageQuality;
  final bool watermarkEnabled;
  final bool gridOverlay;
  final int captureTimer;
  final String aspectRatio;

  const AppSettings({
    this.imageQuality = 'High',
    this.watermarkEnabled = false,
    this.gridOverlay = false,
    this.captureTimer = 0,
    this.aspectRatio = 'Full',
  });

  AppSettings copyWith({
    String? imageQuality,
    bool? watermarkEnabled,
    bool? gridOverlay,
    int? captureTimer,
    String? aspectRatio,
  }) {
    return AppSettings(
      imageQuality: imageQuality ?? this.imageQuality,
      watermarkEnabled: watermarkEnabled ?? this.watermarkEnabled,
      gridOverlay: gridOverlay ?? this.gridOverlay,
      captureTimer: captureTimer ?? this.captureTimer,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  final Box _box;

  AppSettingsNotifier(this._box)
    : super(
        AppSettings(
          imageQuality: _box.get(
            AppConstants.imageQualityKey,
            defaultValue: 'High',
          ),
          watermarkEnabled: _box.get(
            AppConstants.watermarkKey,
            defaultValue: false,
          ),
          gridOverlay: _box.get(
            AppConstants.gridOverlayKey,
            defaultValue: false,
          ),
          captureTimer: _box.get(AppConstants.timerKey, defaultValue: 0),
        ),
      );

  void setImageQuality(String quality) {
    state = state.copyWith(imageQuality: quality);
    _box.put(AppConstants.imageQualityKey, quality);
  }

  void toggleWatermark() {
    state = state.copyWith(watermarkEnabled: !state.watermarkEnabled);
    _box.put(AppConstants.watermarkKey, state.watermarkEnabled);
  }

  void toggleGridOverlay() {
    state = state.copyWith(gridOverlay: !state.gridOverlay);
    _box.put(AppConstants.gridOverlayKey, state.gridOverlay);
  }

  void setTimer(int seconds) {
    state = state.copyWith(captureTimer: seconds);
    _box.put(AppConstants.timerKey, seconds);
  }

  void setAspectRatio(String ratio) {
    state = state.copyWith(aspectRatio: ratio);
  }
}

// ─── Onboarding Provider ──────────────────────────────────────────────────────
final onboardingCompleteProvider = Provider<bool>((ref) {
  final box = Hive.box('settings');
  return box.get(AppConstants.onboardingKey, defaultValue: false);
});
