import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/user_settings_entity.dart';
import '../../data/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

class UserSettingsNotifier extends StateNotifier<UserSettingsEntity> {
  final SettingsRepository _repository;
  final Ref _ref;
  final String _userId;

  UserSettingsNotifier(this._repository, this._ref, this._userId)
      : super(const UserSettingsEntity()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _repository.getSettings(_userId);
    state = settings;
    _applySettings(settings);
  }

  Future<void> updateSettings(UserSettingsEntity newSettings) async {
    state = newSettings;
    _applySettings(newSettings);
    await _repository.saveSettings(_userId, newSettings);
  }

  void _applySettings(UserSettingsEntity settings) {
    // Apply Theme Mode
    ThemeMode mode;
    switch (settings.themeMode) {
      case 'light':
        mode = ThemeMode.light;
        break;
      case 'dark':
        mode = ThemeMode.dark;
        break;
      default:
        mode = ThemeMode.system;
    }
    _ref.read(themeControllerProvider.notifier).setThemeMode(mode);

    // Apply Seed Color
    try {
      final seedColor = AppSeedColor.values.firstWhere((e) => e.name == settings.seedColor);
      _ref.read(themeControllerProvider.notifier).setSeedColor(seedColor);
    } catch (_) {}

    // Apply Locale
    _ref.read(localeControllerProvider.notifier).setLocale(Locale(settings.language));

    // Apply Private Mode
    _ref.read(privateModeProvider.notifier).state = settings.privateMode;
  }
}

final userSettingsProvider = StateNotifierProvider<UserSettingsNotifier, UserSettingsEntity>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  final userId = user?.uid ?? 'guest_user';
  return UserSettingsNotifier(repo, ref, userId);
});
