import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Shared encrypted storage wrapper for the Sanctum Bearer token.
class TokenStorage {
  TokenStorage._();

  static const _tokenKey = 'auth_token';
  static const _storage = FlutterSecureStorage();

  static Future<String?> readToken() => _storage.read(key: _tokenKey);

  static Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  static Future<void> deleteToken() => _storage.delete(key: _tokenKey);
}
