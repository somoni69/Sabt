import 'package:dio/dio.dart';

/// Структурированная ошибка API Sabt (поддержка 422 errors, 429 retry_after, сетевых сбоев).
class ApiError implements Exception {
  const ApiError({
    required this.message,
    this.errors,
    this.retryAfter,
    this.statusCode,
  });

  final String message;
  final Map<String, List<String>>? errors;
  final int? retryAfter;
  final int? statusCode;

  factory ApiError.fromJson(
    Map<String, dynamic> json, {
    String? retryAfterHeader,
    int? statusCode,
  }) {
    final parsedErrors = (json['errors'] as Map?)?.map(
      (key, value) => MapEntry(
        key.toString(),
        value is List
            ? value.map((e) => e.toString()).toList()
            : [value.toString()],
      ),
    );
    final rawRetry = json['retry_after'];
    final retryAfter = switch (rawRetry) {
      num() => rawRetry.ceil(),
      String() => int.tryParse(rawRetry),
      _ => int.tryParse(retryAfterHeader ?? ''),
    };

    String resolved = (json['message'] as String?)?.trim() ?? '';
    if (resolved.isEmpty && parsedErrors != null && parsedErrors.isNotEmpty) {
      final first = parsedErrors.values.first;
      if (first.isNotEmpty) resolved = first.first;
    }
    if (resolved.isEmpty) {
      resolved = 'Не удалось выполнить запрос. Попробуйте ещё раз.';
    }

    return ApiError(
      message: resolved,
      errors: parsedErrors,
      retryAfter: retryAfter,
      statusCode: statusCode,
    );
  }

  factory ApiError.fromDio(DioException error) {
    final data = error.response?.data;
    final statusCode = error.response?.statusCode;
    if (data is Map) {
      return ApiError.fromJson(
        Map<String, dynamic>.from(data),
        retryAfterHeader: error.response?.headers.value('retry-after'),
        statusCode: statusCode,
      );
    }

    final friendly = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        'Сервер не отвечает. Проверьте интернет и попробуйте снова.',
      DioExceptionType.connectionError =>
        'Нет подключения к интернету. Проверьте сеть.',
      _ => 'Ошибка связи с сервером. Попробуйте позже.',
    };

    return ApiError(message: friendly, statusCode: statusCode);
  }

  String? fieldError(String field) {
    final list = errors?[field];
    return (list != null && list.isNotEmpty) ? list.first : null;
  }

  @override
  String toString() => message;
}
