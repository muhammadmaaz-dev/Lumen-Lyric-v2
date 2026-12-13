import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:musicapp/core/configs/theme/app_theme.dart';
import 'package:musicapp/pages/onboarding/onboarding_wrapper.dart';
import 'package:musicapp/provider/theme_provider.dart';
import 'package:musicapp/controller/audio_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Dark AMOLED error fallback so no white/grey crash screen ever appears
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return const ColoredBox(
      color: Color(0xFF000000),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Unable to render this view.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  };

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();

  final savedThemeString = prefs.getString('theme_mode');
  final initialTheme = ThemeMode.values.firstWhere(
    (e) => e.toString() == savedThemeString,
    orElse: () => ThemeMode.dark,
  );

  // Guard audio service init so startup can never hang or block runApp()
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.example.musicapp.channel.audio',
      androidNotificationChannelName: 'Audio playback',
      androidNotificationOngoing: true,
    );
  } catch (e) {
    debugPrint('JustAudioBackground.init skipped: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        themeModeProvider.overrideWith((ref) => initialTheme),
      ],
      child: const MyApp(),
    ),
  );

  _initializeInBackground();
}

Future<void> _initializeInBackground() async {
  try {
    await AudioController.instance.loadSongsFromCache();
    await Future.delayed(const Duration(milliseconds: 120));
    await AudioController.instance.loadSongsInBackground();
  } catch (e) {
    debugPrint('Background media init error: $e');
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Lumen Lyric',
          color: const Color(0xFF000000),
          theme: AppTheme.lighttheme,
          darkTheme: AppTheme.darktheme,
          themeMode: themeMode,
          themeAnimationDuration: Duration.zero,
          home: child ?? const OnboardingWrapper(),
        );
      },
      child: const OnboardingWrapper(),
    );
  }
}
