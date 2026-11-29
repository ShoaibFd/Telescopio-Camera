import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:telescopio_camera/ads/ads_service.dart';
import 'package:telescopio_camera/core/theme/app_theme.dart';
import 'package:telescopio_camera/core/utils/app_providers.dart';
import 'package:telescopio_camera/core/utils/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    await Hive.openBox('settings');
  } catch (_) {}

  // Google Mobile Ads. Android only - a no-op everywhere else.
  // Awaiting it here means the very first screen's banner and the first
  // interstitial already have something warmed up behind them.
  await AdsService.instance.initialize();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Telescopio Camera',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      onGenerateRoute: AppRouter.generateRoute,
      initialRoute: AppRouter.splash,
    );
  }
}
