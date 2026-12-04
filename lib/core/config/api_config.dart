import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Конфигурация API Sabt (берётся из `.env`, с безопасным fallback для тестов).
abstract final class ApiConfig {
  static const defaultBaseUrl = 'https://api.sabt.tj/api';

  static String get baseUrl {
    if (!dotenv.isInitialized) return defaultBaseUrl;
    final raw = dotenv.maybeGet('API_URL')?.trim();
    return (raw == null || raw.isEmpty) ? defaultBaseUrl : raw;
  }

  static Future<void> load() async {
    try {
      await dotenv.load();
    } catch (_) {
      // В тестовой среде или без .env используем defaultBaseUrl.
    }
  }
}
