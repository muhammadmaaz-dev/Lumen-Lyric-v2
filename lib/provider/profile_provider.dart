import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:musicapp/provider/theme_provider.dart';

final profileImageProvider = Provider<String>((ref) {
  return 'assets/images/6.jpg';
});

final userNameProvider = StateProvider<String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString('user_name') ?? 'Guest';
});
