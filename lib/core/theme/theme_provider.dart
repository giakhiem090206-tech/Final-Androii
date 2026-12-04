import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';

const String _kThemeModeKey = 'pref_theme_mode';
const String _kSeedColorKey = 'pref_seed_color';

class ThemeSettings {
  final ThemeMode themeMode;
  final AppSeedColor seedColor;

  const ThemeSettings({
    required this.themeMode,
    required this.seedColor,
  });

  ThemeSettings copyWith({
    ThemeMode? themeMode,
    AppSeedColor? seedColor,
  }) {
    return ThemeSettings(
      themeMode: themeMode ?? this.themeMode,
      seedColor: seedColor ?? this.seedColor,
    );
  }
}

class ThemeController extends StateNotifier<ThemeSettings> {
  final SharedPreferences _prefs;

  ThemeController(this._prefs)
      : super(ThemeSettings(
          themeMode: _loadThemeMode(_prefs),
          seedColor: _loadSeedColor(_prefs),
        ));

  static ThemeMode _loadThemeMode(SharedPreferences prefs) {
    final val = prefs.getString(_kThemeModeKey);
    switch (val) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static AppSeedColor _loadSeedColor(SharedPreferences prefs) {
    final val = prefs.getString(_kSeedColorKey);
    try {
      if (val != null) {
        return AppSeedColor.values.firstWhere((e) => e.name == val);
      }
    } catch (_) {}
    return AppSeedColor.green;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_kThemeModeKey, mode.name);
  }

  Future<void> setSeedColor(AppSeedColor seedColor) async {
    state = state.copyWith(seedColor: seedColor);
    await _prefs.setString(_kSeedColorKey, seedColor.name);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize sharedPreferences in main()');
});

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemeSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeController(prefs);
});
