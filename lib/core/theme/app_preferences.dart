import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists appearance and language preferences on the device.
/// Language switching is wired at app level; full per-screen translation is a separate localization pass.
class AppPreferences extends ChangeNotifier {
  AppPreferences([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('ar');
  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;

  Future<void> load() async {
    try {
      final theme = await _storage.read(key: 'freshguard.theme');
      final language = await _storage.read(key: 'freshguard.language');
      _themeMode = switch (theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      _locale = language == 'en' ? const Locale('en') : const Locale('ar');
    } catch (error) {
      // Keep safe defaults if secure storage is temporarily unavailable.
      debugPrint('FreshGuard preferences restore failed: $error');
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) async {
    _themeMode = value;
    await _storage.write(
        key: 'freshguard.theme',
        value: switch (value) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          _ => 'system'
        });
    notifyListeners();
  }

  Future<void> setLocale(Locale value) async {
    _locale = value;
    await _storage.write(key: 'freshguard.language', value: value.languageCode);
    notifyListeners();
  }
}
