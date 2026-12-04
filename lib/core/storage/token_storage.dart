import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Абстракция безопасного хранения Sanctum-токена и кэша профиля.
abstract interface class TokenStorage {
  Future<String?> readToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();

  Future<String?> readProfileJson();
  Future<void> saveProfileJson(String json);
  Future<void> clearProfileJson();
}

/// Продакшн-реализация поверх `FlutterSecureStorage` (ключи идентичны `app_business`).
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? _defaultStorage;

  static const _defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static const _tokenKey = 'accessToken';
  static const _profileKey = 'profile';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  @override
  Future<String?> readProfileJson() => _storage.read(key: _profileKey);

  @override
  Future<void> saveProfileJson(String json) =>
      _storage.write(key: _profileKey, value: json);

  @override
  Future<void> clearProfileJson() => _storage.delete(key: _profileKey);
}

/// In-memory реализация для unit/widget тестов без платформенных каналов.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({String? initialToken, String? initialProfileJson})
    : _token = initialToken,
      _profileJson = initialProfileJson;

  String? _token;
  String? _profileJson;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readProfileJson() async => _profileJson;

  @override
  Future<void> saveProfileJson(String json) async => _profileJson = json;

  @override
  Future<void> clearProfileJson() async => _profileJson = null;
}
