import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/core/configs/theme/app_theme.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/models/progressbar_model.dart';
import 'package:musicapp/pages/full_player.dart';
import 'package:musicapp/provider/audio_provider.dart';
import 'package:musicapp/provider/theme_provider.dart';
import 'package:musicapp/widgets/floating_mini_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final sampleSong = LocalSongModel(
    id: 101,
    title:
        'Aaj Ki Raat Stree 2 Full Song Extended Version Tamannaah Bhatia Sachin-Jigar Madhubanti Divya',
    artist: 'Sachin-Jigar, Madhubanti Bagchi, Divya Kumar, Amitabh Bhattacharya',
    uri: '/storage/emulated/0/Music/aaj_ki_raat.mp3',
    duration: 215000,
    albumArt: '',
  );

  Future<SharedPreferences> setupPrefs() async {
    SharedPreferences.setMockInitialValues({
      'show_lottie_convert': false,
      'onboarding_complete': true,
    });
    return SharedPreferences.getInstance();
  }

  void setActiveSong(LocalSongModel? song) {
    final controller = AudioController.instance;
    if (song == null) {
      controller.currentIndex.value = -1;
      controller.songs.value = [];
    } else {
      controller.songs.value = [song];
      controller.currentIndex.value = 0;
    }
  }

  tearDown(() {
    setActiveSong(null);
  });

  testWidgets(
    'FullPlayer renders with zero overflow and unified light surface on compact 360x640 screen',
    (tester) async {
      final prefs = await setupPrefs();
      setActiveSong(sampleSong);

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            progressProvider.overrideWith(
              (ref) => Stream.value(
                ProgressBarState(
                  current: const Duration(seconds: 42),
                  total: const Duration(minutes: 3, seconds: 35),
                ),
              ),
            ),
          ],
          child: ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (context, _) => MaterialApp(
              theme: AppTheme.lighttheme,
              darkTheme: AppTheme.darktheme,
              themeMode: ThemeMode.light,
              home: const FullPlayer(),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      // Zero RenderFlex bottom overflow errors
      expect(tester.takeException(), isNull);

      // Unified surface color across header and body (no AppBar color mismatch)
      expect(find.byType(AppBar), findsNothing);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFF3F4F6));

      // Title constrained cleanly to maxLines: 2 with ellipsis
      final titleText = tester.widget<Text>(find.text(sampleSong.title));
      expect(titleText.maxLines, 2);
      expect(titleText.overflow, TextOverflow.ellipsis);
      expect(find.text('Now Playing'), findsOneWidget);
      expect(find.text('Lyrics'), findsOneWidget);

      // "No Lyrics Available" must be fully visible inside the collapsed sheet
      final noLyricsFinder = find.text('No Lyrics Available');
      expect(noLyricsFinder, findsOneWidget);
      final noLyricsRect = tester.getRect(noLyricsFinder);
      expect(noLyricsRect.bottom, lessThanOrEqualTo(640.0));

      // Expand & collapse original Lyrics sheet cleanly with zero overflow
      await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
    },
  );

  testWidgets(
    'FullPlayer renders with zero overflow and unified pure black AMOLED dark surface on 390x844',
    (tester) async {
      final prefs = await setupPrefs();
      setActiveSong(sampleSong);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            progressProvider.overrideWith(
              (ref) => Stream.value(
                ProgressBarState(
                  current: const Duration(seconds: 15),
                  total: const Duration(minutes: 4, seconds: 10),
                ),
              ),
            ),
          ],
          child: ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (context, _) => MaterialApp(
              theme: AppTheme.lighttheme,
              darkTheme: AppTheme.darktheme,
              themeMode: ThemeMode.dark,
              home: const FullPlayer(),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsNothing);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF000000));
      final noLyricsRect = tester.getRect(find.text('No Lyrics Available'));
      expect(noLyricsRect.bottom, lessThanOrEqualTo(844.0));
    },
  );

  testWidgets(
    'FloatingMiniPlayer has no bottom black bar and smoothly opens & closes FullPlayer',
    (tester) async {
      final prefs = await setupPrefs();
      setActiveSong(sampleSong);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            progressProvider.overrideWith(
              (ref) => Stream.value(
                ProgressBarState(
                  current: const Duration(seconds: 20),
                  total: const Duration(minutes: 3, seconds: 0),
                ),
              ),
            ),
          ],
          child: ScreenUtilInit(
            designSize: const Size(360, 800),
            builder: (context, _) => MaterialApp(
              theme: AppTheme.lighttheme,
              darkTheme: AppTheme.darktheme,
              themeMode: ThemeMode.light,
              home: const Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    SizedBox.expand(),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 90,
                      child: FloatingMiniPlayer(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.takeException(), isNull);
      // No harsh black LinearProgressIndicator line under the mini player
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(AnimatedSlide), findsOneWidget);
      expect(find.byType(AnimatedOpacity), findsOneWidget);
      expect(find.text(sampleSong.title), findsOneWidget);

      // Tap mini player to expand smoothly into FullPlayer
      await tester.tap(find.text(sampleSong.title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byType(FullPlayer), findsOneWidget);
      expect(find.text('Now Playing'), findsOneWidget);

      // Tap down chevron to collapse back cleanly to Mini Player
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byType(FullPlayer), findsNothing);
      expect(find.byType(FloatingMiniPlayer), findsOneWidget);
    },
  );
}
