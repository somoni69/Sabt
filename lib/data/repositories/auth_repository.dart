import 'package:dio/dio.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/network/device_name_service.dart';
import 'package:sabt/core/network/safe_parser.dart';
import 'package:sabt/domain/models/user_profile.dart';

/// Репозиторий авторизации, простой SMS-регистрации и восстановления пароля Sabt API.
class AuthRepository {
  AuthRepository({
    required this._dio,
    this._deviceNameService = const DeviceNameService(),
  });

  final Dio _dio;
  final DeviceNameService _deviceNameService;

  Future<AuthResult> loginByPassword({
    required String phone,
    required String password,
  }) async {
    try {
      final deviceName = await _deviceNameService.resolve();
      final response = await _dio.post<dynamic>(
        '/dashboard/auth/login-by-password',
        data: {
          'phone': phone.replaceAll(' ', ''),
          'password': password,
          'device_name': ?deviceName,
        },
      );
      return AuthResult.fromJson(response.safeMap);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(
        message: 'Ошибка обработки ответа сервера: ${error.message}',
      );
    }
  }

  /// Шаг 1 регистрации: отправка SMS-кода на новый номер (+992).
  Future<void> sendRegisterOtp({required String phone}) async {
    try {
      await _dio.post<dynamic>(
        '/mobile/auth/send-otp',
        data: {'phone': phone.replaceAll(' ', '')},
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// Проверка 4-значного SMS-кода (используется и в регистрации, и в сбросе пароля).
  Future<void> verifyPhoneOtp({
    required String phone,
    required String otp,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/mobile/auth/verify-phone',
        data: {'phone': phone.replaceAll(' ', ''), 'otp': otp.trim()},
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// Финал простой регистрации (без AI/чатов и длинного онбординга).
  /// Бэкенд создаёт аккаунт + компанию, отправляет пароль в SMS и возвращает Sanctum-токен.
  Future<AuthResult> registerSimple({
    required String name,
    required String phone,
    required String otp,
    required String companyName,
  }) async {
    try {
      final normalizedPhone = phone.replaceAll(' ', '');
      final response = await _dio.post<dynamic>(
        '/mobile/auth/register',
        data: {
          'name': name.trim(),
          'phone': normalizedPhone,
          'otp': otp.trim(),
          'companyName': companyName.trim(),
          'companyPhone': normalizedPhone,
        },
      );
      return AuthResult.fromJson(response.safeMap);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(
        message: 'Ошибка обработки ответа сервера: ${error.message}',
      );
    }
  }

  /// Шаг 1 восстановления доступа по SMS для существующего аккаунта.
  Future<void> sendForgotPasswordOtp({required String phone}) async {
    try {
      await _dio.post<dynamic>(
        '/mobile/forgot-password',
        data: {'phone': phone.replaceAll(' ', '')},
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// Шаг 2 восстановления: установка нового пароля по SMS-коду.
  Future<void> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/mobile/reset-password',
        data: {
          'phone': phone.replaceAll(' ', ''),
          'otp': otp.trim(),
          'password': newPassword,
        },
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// Выход на сервере (отзыв текущего Sanctum-токена и привязанного FCM-токена).
  Future<void> logout({String? deviceToken}) async {
    try {
      await _dio.get<dynamic>(
        '/dashboard/profile/logout',
        queryParameters: (deviceToken != null && deviceToken.isNotEmpty)
            ? {'deviceToken': deviceToken}
            : null,
      );
    } catch (_) {
      // Локальная очистка токена должна выполняться даже при отсутствии сети.
    }
  }
}
