import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<void> saveToken(String token);
  Future<String?> readToken();
  Future<void> deleteToken();
}

class SecureTokenStorage implements TokenStorage {
  static const String _tokenKey = 'jwt_access_token';
  final FlutterSecureStorage _storage;

  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveToken(String token) async {
    try {
      await _storage.write(key: _tokenKey, value: token);
    } catch (error) {
      throw SecureStorageFailure('Nao foi possivel salvar a sessao segura.');
    }
  }

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (error) {
      throw SecureStorageFailure('Nao foi possivel ler a sessao segura.');
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _storage.delete(key: _tokenKey);
    } catch (error) {
      throw SecureStorageFailure('Nao foi possivel remover a sessao segura.');
    }
  }
}

class SecureStorageFailure implements Exception {
  final String message;

  const SecureStorageFailure(this.message);

  @override
  String toString() => message;
}
