import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicapp/main.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/provider/theme_provider.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestHomeNotifier extends HomeNotifier {
  _TestHomeNotifier() : super() {
    state = const HomeState(
      isLoading: false,
      isLoaded: true,
      permissionStatus: VisualMediaPermissionStatus(
        video: MediaPermissionState.granted,
        photo: MediaPermissionState.granted,
      ),
    );
  }

  @override
  Future<void> fetchLocalVideos({
    bool forceRefresh = false,
    bool requestPermission = true,
  }) async {}
}

void main() {
  testWidgets(
    'MyApp renders dark AMOLED MainNavigation shell without layout errors across all 3 tabs',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'onboarding_complete': true,
        'user_name': 'Maaz',
        'theme_mode': ThemeMode.dark.toString(),
      });
      final prefs = await SharedPreferences.getInstance();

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
            themeModeProvider.overrideWith((ref) => ThemeMode.dark),
            homeProvider.overrideWith((ref) => _TestHomeNotifier()),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Verify zero Flutter build/layout errors
      expect(tester.takeException(), isNull);

      // Verify dark theme AMOLED black canvas & Home shell visible on frame 1
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.darkTheme?.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(materialApp.darkTheme?.canvasColor, const Color(0xFF000000));
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Videos'), findsOneWidget);
      expect(find.text('Photos'), findsOneWidget);

      // Toggle Photos pill cleanly
      await tester.tap(find.text('Photos'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);

      // Switch to Local Media tab (2nd tab)
      await tester.tap(find.byIcon(Icons.library_music_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Local Media'), findsOneWidget);

      // Switch to Profile / Settings tab (3rd tab)
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Maaz'), findsOneWidget);
    },
  );
}
