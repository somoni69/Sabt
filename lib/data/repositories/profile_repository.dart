import 'package:dio/dio.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/network/safe_parser.dart';
import 'package:sabt_lite/domain/models/user_profile.dart';

/// Репозиторий профиля, смены пароля, удаления аккаунта и активных сессий Sabt API.
class ProfileRepository {
  ProfileRepository({required this._dio});

  static const _profilePath = '/mobile/profile';

  final Dio _dio;

  Future<UserProfile> fetchProfile() async {
    try {
      final response = await _dio.get<dynamic>(_profilePath);
      final data = SafeParser.map(response.safeMap, 'data');
      return UserProfile.fromJson(data);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  Future<UserProfile> updateProfile({
    required String name,
    String? specialty,
    String? description,
    String? password,
    String? passwordConfirmation,
  }) async {
    try {
      final payload = <String, dynamic>{
        '_method': 'PUT',
        'name': name.trim(),
        if (specialty != null) 'specialty': specialty.trim(),
        if (description != null) 'description': description.trim(),
        if (password != null && password.isNotEmpty) ...{
          'password': password,
          'password_confirmation': passwordConfirmation ?? password,
        },
      };

      final response = await _dio.post<dynamic>(
        _profilePath,
        data: FormData.fromMap(payload),
      );
      final data = SafeParser.map(response.safeMap, 'data');
      return UserProfile.fromJson(data);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  Future<void> sendDeleteOtp() async {
    try {
      await _dio.post<dynamic>('$_profilePath/delete-otp');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  Future<void> deleteAccount({required String otp}) async {
    try {
      await _dio.delete<dynamic>(_profilePath, data: {'otp': otp.trim()});
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  Future<List<SessionInfo>> fetchSessions() async {
    try {
      final response = await _dio.get<dynamic>('$_profilePath/sessions');
      final list = SafeParser.list(response.safeMap, 'data');
      return [
        for (final item in list)
          if (item is Map)
            SessionInfo.fromJson(Map<String, dynamic>.from(item)),
      ];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  Future<void> terminateSession(String id) async {
    try {
      await _dio.delete<dynamic>('$_profilePath/sessions/$id');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  Future<void> terminateOtherSessions() async {
    try {
      await _dio.post<dynamic>('$_profilePath/sessions/terminate-others');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }
}
