import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the user's login/password in the OS keychain (iOS) / keystore
/// (Android). Values are encrypted by the platform, never written in plain text.
class SecureStore {
  static const _storage = FlutterSecureStorage();

  static const _kLogin = 'ztu_login';
  static const _kPassword = 'ztu_password';

  Future<void> saveCredentials(String login, String password) async {
    await _storage.write(key: _kLogin, value: login);
    await _storage.write(key: _kPassword, value: password);
  }

  Future<({String login, String password})?> readCredentials() async {
    final login = await _storage.read(key: _kLogin);
    final password = await _storage.read(key: _kPassword);
    if (login == null || password == null) return null;
    return (login: login, password: password);
  }

  Future<void> clear() async {
    await _storage.delete(key: _kLogin);
    await _storage.delete(key: _kPassword);
  }
}
