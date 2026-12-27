import 'package:flutter/material.dart';

/// Mengelola preferensi global aplikasi KuyGo Passenger:
/// Mode tampilan (Terang / Gelap) dan Bahasa (Indonesia / English).
class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final AppSettingsController instance = AppSettingsController._();

  bool _isDarkMode = false;
  String _languageCode = 'id'; // 'id' atau 'en'

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  String get languageCode => _languageCode;
  bool get isEnglish => _languageCode == 'en';
  String get languageLabel => isEnglish ? 'English' : 'Bahasa Indonesia';

  void setDarkMode(bool value) {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    notifyListeners();
  }

  void setLanguage(String code) {
    if (_languageCode == code) return;
    _languageCode = code;
    notifyListeners();
  }

  void toggleLanguage() {
    setLanguage(isEnglish ? 'id' : 'en');
  }
}
