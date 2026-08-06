import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appSettingsControllerProvider =
    NotifierProvider<AppSettingsController, AppSettingsState>(AppSettingsController.new);

class AppSettingsState {
  final String displayName;
  final ThemeMode themeMode;

  const AppSettingsState({
    this.displayName = 'BetFinder user',
    this.themeMode = ThemeMode.system,
  });

  AppSettingsState copyWith({
    String? displayName,
    ThemeMode? themeMode,
  }) {
    return AppSettingsState(
      displayName: displayName ?? this.displayName,
      themeMode: themeMode ?? this.themeMode,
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
}
