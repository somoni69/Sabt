import 'dart:async';
import 'dart:io' show HttpClient;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:sabt/core/config/api_config.dart';

/// Пути авторизации и выхода: 401 здесь — ошибка данных, а не отозванный сеанс.
const _authPaths = [
  '/mobile/login',
  '/mobile/forgot-password',
  '/mobile/reset-password',
  '/mobile/auth/',
  '/dashboard/auth/',
  '/dashboard/profile/logout',
];

bool isRevokedSession(DioException error, String? token) {
  if (error.response?.statusCode != 401) return false;
  if (token == null || token.isEmpty) return false;
  final options = error.requestOptions;
  if (options.headers['Authorization'] != 'Bearer $token') return false;
  final path = options.uri.path;
  return !_authPaths.any(path.contains);
}

/// Фабрика `Dio`-клиента Sabt API с Sanctum Bearer-авторизацией и обработкой 401.
class SabtApiClient {
  /// Сколько держать свободное соединение открытым. По умолчанию Dio закрывает
  /// его через 3 с, и почти каждое нажатие заново платит за TCP + TLS.
  static const connectionIdleTimeout = Duration(seconds: 30);

  static Dio _createDio(String baseUrl) =>
      Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Accept': 'application/json'},
          ),
        )
        ..httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () =>
              HttpClient()..idleTimeout = connectionIdleTimeout,
        );

  SabtApiClient({
    required String? Function() readToken,
    Future<void> Function()? onSessionExpired,
    String? baseUrl,
    Dio? dio,
  }) : dio = dio ?? _createDio(baseUrl ?? ApiConfig.baseUrl) {
    var expiring = false;

    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          final uri = Uri.tryParse(options.baseUrl);
          if (uri != null && !uri.host.contains('sabt.tj')) {
            options.headers['Host'] = 'backend.test';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          final token = readToken();
          if (!expiring &&
              onSessionExpired != null &&
              isRevokedSession(error, token)) {
            expiring = true;
            unawaited(onSessionExpired().whenComplete(() => expiring = false));
          }
          handler.next(error);
        },
      ),
    );

    if (kDebugMode) {
      this.dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: false,
          responseHeader: false,
        ),
      );
    }
  }

  final Dio dio;
}
