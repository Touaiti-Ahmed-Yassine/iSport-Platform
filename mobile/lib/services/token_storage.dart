import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted JWT and session metadata storage using `flutter_secure_storage`.
class TokenStorage {
  const TokenStorage({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  static const String _tokenKey = 'jwt_token';
  static const String _loginKey = 'user_login';

  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  Future<void> saveLogin(String login) =>
      _storage.write(key: _loginKey, value: login);

  Future<String?> getLogin() => _storage.read(key: _loginKey);

  Future<void> deleteLogin() => _storage.delete(key: _loginKey);

  Future<void> saveSession({required String token, required String login}) async {
    await saveToken(token);
    await saveLogin(login);
  }

  Future<void> clearSession() async {
    await deleteToken();
    await deleteLogin();
  }
}
