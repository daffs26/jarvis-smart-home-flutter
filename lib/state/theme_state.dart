import 'package:flutter/material.dart';

/// State controller global untuk pengaturan tema terang / gelap.
/// Menggunakan ChangeNotifier bawaan Flutter agar ringan tanpa package eksternal.
class ThemeState extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void reset() {
    _themeMode = ThemeMode.light;
    notifyListeners();
  }
}
