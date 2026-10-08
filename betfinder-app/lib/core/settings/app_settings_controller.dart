import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appSettingsControllerProvider =
    NotifierProvider<AppSettingsController, AppSettingsState>(
        AppSettingsController.new);

enum AppLanguage { system, english, amharic }

class AppSettingsState {
  final String displayName;
  final ThemeMode themeMode;
  final AppLanguage language;

  const AppSettingsState({
    this.displayName = 'የኔ ቤት user',
    this.themeMode = ThemeMode.system,
    this.language = AppLanguage.system,
  });

  Locale? get locale {
    return switch (language) {
      AppLanguage.system => null,
      AppLanguage.english => const Locale('en'),
      AppLanguage.amharic => const Locale('am'),
    };
  }

  AppSettingsState copyWith({
    String? displayName,
    ThemeMode? themeMode,
    AppLanguage? language,
  }) {
    return AppSettingsState(
      displayName: displayName ?? this.displayName,
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}

class AppSettingsController extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() => const AppSettingsState();

  void setDisplayName(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return;
    state = state.copyWith(displayName: cleaned);
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setLanguage(AppLanguage language) {
    state = state.copyWith(language: language);
  }
}
