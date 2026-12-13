import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicapp/pages/onboarding/welcome_screen.dart';
import 'package:musicapp/pages/main_navigation.dart';
import 'package:musicapp/provider/theme_provider.dart';

class OnboardingWrapper extends ConsumerWidget {
  const OnboardingWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final isComplete = prefs.getBool('onboarding_complete') ?? false;

    if (isComplete) {
      return const MainNavigation();
    }
    return const WelcomeScreen();
  }
}
