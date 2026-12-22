import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Приветствие относится к устройству, а не к сессии конкретного мастера.
abstract final class WelcomeStorage {
  static const _key = 'sabt.welcomeSeen';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static Future<bool> shouldShow() async {
    try {
      final seen = await _storage
          .read(key: _key)
          .timeout(const Duration(seconds: 1));
      return seen == null;
    } catch (_) {
      // Ошибка или задержка хранилища не должна блокировать вход.
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      await _storage.write(key: _key, value: '1');
    } catch (_) {
      // В текущем запуске приветствие всё равно уже закрыто.
    }
  }
}
