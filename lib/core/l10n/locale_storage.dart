import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sabt/core/l10n/app_language.dart';

/// Хранилище выбранного пользователем языка приложения.
abstract interface class LocaleStorage {
  Future<AppLanguage?> readLanguage();
  Future<void> saveLanguage(AppLanguage language);
}

/// Продакшн-реализация поверх `FlutterSecureStorage`.
class SecureLocaleStorage implements LocaleStorage {
  SecureLocaleStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? _defaultStorage;

  static const _defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static const _localeKey = 'appLocale';

  final FlutterSecureStorage _storage;

  @override
  Future<AppLanguage?> readLanguage() async {
    final raw = await _storage.read(key: _localeKey);
    if (raw == null || raw.isEmpty) return null;
    return AppLanguage.fromCode(raw);
  }

  @override
  Future<void> saveLanguage(AppLanguage language) =>
      _storage.write(key: _localeKey, value: language.code);
}

/// In-memory реализация для unit/widget тестов.
class InMemoryLocaleStorage implements LocaleStorage {
  InMemoryLocaleStorage({AppLanguage? initialLanguage})
    : _language = initialLanguage;

  AppLanguage? _language;

  @override
  Future<AppLanguage?> readLanguage() async => _language;

  @override
  Future<void> saveLanguage(AppLanguage language) async => _language = language;
}
