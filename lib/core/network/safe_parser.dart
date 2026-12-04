import 'package:dio/dio.dart';

extension ResponseSafeParser on Response<dynamic> {
  Map<String, dynamic> get safeMap {
    final value = data;
    if (value == null) {
      throw const FormatException('Ответ от сервера пуст');
    }
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Неверный формат ответа сервера');
  }
}

abstract final class SafeParser {
  static Map<String, dynamic> map(dynamic json, String key) {
    if (json is Map) {
      final value = json[key];
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
    }
    return const {};
  }

  static List<dynamic> list(dynamic json, String key) {
    if (json is Map) {
      final value = json[key];
      if (value is List<dynamic>) return value;
    }
    return const [];
  }
}
