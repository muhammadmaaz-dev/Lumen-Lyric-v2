import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicapp/provider/theme_provider.dart';

class SearchState {
  final List<String> history;

  const SearchState({this.history = const []});

  SearchState copyWith({List<String>? history}) {
    return SearchState(history: history ?? this.history);
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  final SharedPreferences prefs;
  static const String _historyKey = 'local_search_history';

  SearchNotifier(this.prefs) : super(const SearchState()) {
    _loadHistory();
  }

  void _loadHistory() {
    try {
      final stored = prefs.getStringList(_historyKey);
      state = state.copyWith(history: stored ?? const []);
    } catch (_) {
      prefs.remove(_historyKey);
      state = state.copyWith(history: const []);
    }
  }

  void addToHistory(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final updated = List<String>.from(state.history);
    updated.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    updated.insert(0, trimmed);

    final capped = updated.length > 10 ? updated.sublist(0, 10) : updated;
    prefs.setStringList(_historyKey, capped);
    state = state.copyWith(history: capped);
  }

  void removeFromHistory(String query) {
    final updated = List<String>.from(state.history)..remove(query);
    prefs.setStringList(_historyKey, updated);
    state = state.copyWith(history: updated);
  }

  void clearHistory() {
    prefs.remove(_historyKey);
    state = state.copyWith(history: const []);
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((
  ref,
) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SearchNotifier(prefs);
});
