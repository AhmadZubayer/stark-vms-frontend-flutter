import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController({ThemeMode initialMode = ThemeMode.system, this.preferences})
    : super(initialMode);

  static const _preferenceKey = 'theme_mode';
  final SharedPreferencesAsync? preferences;

  static Future<ThemeController> load() async {
    final preferences = SharedPreferencesAsync();
    String? saved;
    try {
      saved = await preferences.getString(_preferenceKey);
    } on PlatformException {
      // The system theme is still available when preference storage fails.
    }
    return ThemeController(
      initialMode: switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      preferences: preferences,
    );
  }

  void toggle(Brightness currentBrightness) {
    value = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    unawaited(_persist(value));
  }

  Future<void> _persist(ThemeMode mode) async {
    try {
      await preferences?.setString(_preferenceKey, mode.name);
    } on PlatformException {
      // Keep the selected theme active for the current session.
    }
  }
}
