import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppearancePreferences {
  const AppearancePreferences({
    required this.themeMode,
    required this.isKg,
  });

  final ThemeMode themeMode;
  final bool isKg;
}

class AppearanceStorage {
  static const String _themeModeKey = 'atlas_appearance_theme_mode';
  static const String _isKgKey = 'atlas_appearance_is_kg';

  Future<AppearancePreferences> read() async {
    final preferences = await SharedPreferences.getInstance();
    final storedMode = preferences.getString(_themeModeKey);
    final themeMode =
        ThemeMode.values.where((mode) => mode.name == storedMode).firstOrNull ??
            ThemeMode.system;
    return AppearancePreferences(
      themeMode: themeMode,
      isKg: preferences.getBool(_isKgKey) ?? true,
    );
  }

  Future<void> write(AppearancePreferences appearance) async {
    final preferences = await SharedPreferences.getInstance();
    final themeSaved =
        await preferences.setString(_themeModeKey, appearance.themeMode.name);
    if (!themeSaved) {
      throw StateError('Could not save the selected theme.');
    }
    final unitsSaved = await preferences.setBool(_isKgKey, appearance.isKg);
    if (!unitsSaved) {
      throw StateError('Could not save the selected weight unit.');
    }
  }
}
