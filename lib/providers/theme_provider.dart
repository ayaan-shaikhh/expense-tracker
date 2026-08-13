// lib/providers/theme_provider.dart
//
// MONTH 1 CONCEPT: Dark mode — a ChangeNotifier that holds ThemeMode.
// The root MaterialApp listens to this and switches themes.
//
// KEY INSIGHT: ThemeMode.system means "follow the OS". But the toggle
// needs to reflect what the user actually SEES. So isDarkFor(context)
// checks real system brightness when mode is system.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const _key = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  // Use this in widgets instead of a plain `isDark` getter.
  // When mode is ThemeMode.system, we read the actual platform brightness
  // so the toggle always matches what the user sees on screen.
  bool isDarkFor(BuildContext context) {
    if (_mode == ThemeMode.dark) return true;
    if (_mode == ThemeMode.light) return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    _mode = raw == 'dark'
        ? ThemeMode.dark
        : raw == 'light'
            ? ThemeMode.light
            : ThemeMode.system; // first launch = follow OS
    notifyListeners();
  }

  Future<void> toggleFor(BuildContext context) async {
    final currentlyDark = isDarkFor(context);
    _mode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _mode == ThemeMode.dark ? 'dark' : 'light');
  }
}