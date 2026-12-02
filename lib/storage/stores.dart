/// Where the app keeps the sign-in token and the server address.
///
/// The token goes in the platform's secure storage (Keychain on iOS and macOS, Keystore on Android,
/// encrypted storage on web and desktop). It is never written to plain preferences or logs.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'bank_session_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Object {
      return null; // an unreadable store means "signed out", never a crash
    }
  }

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// For tests, and a safe fallback.
class MemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}

abstract class SettingsStore {
  Future<String?> baseUrl();
  Future<void> setBaseUrl(String url);
  Future<String?> themeMode();
  Future<void> setThemeMode(String mode);

  /// Has the person chosen fingerprint/face unlock? (Only ever true after they passed it once.)
  Future<bool> biometricUnlock();
  Future<void> setBiometricUnlock(bool on);
}

class PrefsSettingsStore implements SettingsStore {
  static const _key = 'bank_server_url';

  @override
  Future<String?> baseUrl() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> setBaseUrl(String url) async =>
      (await SharedPreferences.getInstance()).setString(_key, url);

  @override
  Future<String?> themeMode() async =>
      (await SharedPreferences.getInstance()).getString('bank_theme_mode');

  @override
  Future<void> setThemeMode(String mode) async =>
      (await SharedPreferences.getInstance())
          .setString('bank_theme_mode', mode);

  @override
  Future<bool> biometricUnlock() async =>
      (await SharedPreferences.getInstance())
          .getBool('bank_biometric_unlock') ??
      false;

  @override
  Future<void> setBiometricUnlock(bool on) async =>
      (await SharedPreferences.getInstance())
          .setBool('bank_biometric_unlock', on);
}

class MemorySettingsStore implements SettingsStore {
  String? _url;
  String? _theme;

  @override
  Future<String?> baseUrl() async => _url;

  @override
  Future<void> setBaseUrl(String url) async => _url = url;

  @override
  Future<String?> themeMode() async => _theme;

  @override
  Future<void> setThemeMode(String mode) async => _theme = mode;

  bool _biometric = false;

  @override
  Future<bool> biometricUnlock() async => _biometric;

  @override
  Future<void> setBiometricUnlock(bool on) async => _biometric = on;
}
