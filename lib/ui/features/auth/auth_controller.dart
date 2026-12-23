import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/network/sabt_api_client.dart';
import 'package:sabt/core/storage/token_storage.dart';
import 'package:sabt/data/repositories/auth_repository.dart';
import 'package:sabt/data/repositories/profile_repository.dart';
import 'package:sabt/domain/models/user_profile.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

@immutable
class LoginLockout {
  const LoginLockout({required this.phone, required this.secondsLeft});

  final String phone;
  final int secondsLeft;

  String get formatted =>
      '${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')}';
}

/// Контроллер сессии, Sanctum-токена и профиля пользователя Sabt.
class AuthController extends ChangeNotifier {
  AuthController({
    TokenStorage? tokenStorage,
    AuthRepository? authRepository,
    ProfileRepository? profileRepository,
    SabtApiClient? apiClient,
    this.readDeviceToken,
  }) : _storage = tokenStorage ?? SecureTokenStorage() {
    _apiClient =
        apiClient ??
        SabtApiClient(
          readToken: () => _token,
          onSessionExpired: handleSessionExpired,
        );
    _authRepo = authRepository ?? AuthRepository(dio: _apiClient.dio);
    _profileRepo = profileRepository ?? ProfileRepository(dio: _apiClient.dio);
  }

  final TokenStorage _storage;
  final String? Function()? readDeviceToken;
  late final SabtApiClient _apiClient;
  late final AuthRepository _authRepo;
  late final ProfileRepository _profileRepo;

  AuthStatus _status = AuthStatus.initializing;
  String? _token;
  UserProfile? _user;
  bool _isRefreshingProfile = false;
  LoginLockout? _lockout;
  Timer? _lockoutTimer;
  DateTime? _lockoutUntil;
  bool _disposed = false;

  AuthStatus get status => _status;
  Dio get dio => _apiClient.dio;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && (_token?.isNotEmpty ?? false);
  String? get token => _token;
  UserProfile? get user => _user;
  bool get isRefreshingProfile => _isRefreshingProfile;
  LoginLockout? get lockout => _lockout;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lockoutTimer?.cancel();
    super.dispose();
  }

  /// Инициализация при старте приложения: читает токен и кэш профиля из Secure Storage.
  Future<void> initialize({bool refreshInBackground = true}) async {
    try {
      // Оба ключа читаем параллельно: каждое обращение к Keystore/Keychain
      // идёт через платформенный канал и заметно задерживает первый экран.
      final (storedToken, storedProfileJson) = await (
        _storage.readToken(),
        _storage.readProfileJson(),
      ).wait;

      UserProfile? cachedProfile;
      if (storedProfileJson != null && storedProfileJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(storedProfileJson);
          if (decoded is Map) {
            cachedProfile = UserProfile.fromJson(
              Map<String, dynamic>.from(decoded),
            );
          }
        } catch (_) {
          cachedProfile = null;
        }
      }

      if (storedToken != null && storedToken.isNotEmpty) {
        _token = storedToken;
        _user = cachedProfile;
        _status = AuthStatus.authenticated;
        _safeNotify();

        if (refreshInBackground) {
          unawaited(refreshProfile(silent: true));
        }
      } else {
        _token = null;
        _user = null;
        _status = AuthStatus.unauthenticated;
        _safeNotify();
      }
    } catch (_) {
      _token = null;
      _user = null;
      _status = AuthStatus.unauthenticated;
      _safeNotify();
    }
  }

  Future<void> _persistSession(AuthResult result) async {
    _token = result.token;
    _user = result.profile;
    _status = AuthStatus.authenticated;
    _clearLockout();
    await _storage.saveToken(result.token);
    await _storage.saveProfileJson(jsonEncode(result.profile.toJson()));
    _safeNotify();
  }

  Future<void> _persistUser(UserProfile profile) async {
    _user = profile;
    await _storage.saveProfileJson(jsonEncode(profile.toJson()));
    _safeNotify();
  }

  Future<void> loginByPassword({
    required String phone,
    required String password,
  }) async {
    try {
      final result = await _authRepo.loginByPassword(
        phone: phone,
        password: password,
      );
      await _persistSession(result);
    } on ApiError catch (error) {
      if (error.retryAfter != null && error.retryAfter! > 0) {
        _startLockout(phone, error.retryAfter!);
      }
      rethrow;
    }
  }

  Future<void> sendRegisterOtp({required String phone}) =>
      _authRepo.sendRegisterOtp(phone: phone);

  Future<void> verifyPhoneOtp({required String phone, required String otp}) =>
      _authRepo.verifyPhoneOtp(phone: phone, otp: otp);

  Future<void> completeSimpleRegistration({
    required String name,
    required String phone,
    required String otp,
    required String companyName,
  }) async {
    await _authRepo.verifyPhoneOtp(phone: phone, otp: otp);
    final result = await _authRepo.registerSimple(
      name: name,
      phone: phone,
      otp: otp,
      companyName: companyName,
    );
    await _persistSession(result);
  }

  Future<void> sendForgotPasswordOtp({required String phone}) =>
      _authRepo.sendForgotPasswordOtp(phone: phone);

  Future<void> resetPasswordAndLogin({
    required String phone,
    required String otp,
    required String newPassword,
  }) async {
    await _authRepo.resetPassword(
      phone: phone,
      otp: otp,
      newPassword: newPassword,
    );
    final result = await _authRepo.loginByPassword(
      phone: phone,
      password: newPassword,
    );
    await _persistSession(result);
  }

  Future<void> refreshProfile({bool silent = false}) async {
    if (!isAuthenticated) return;
    _isRefreshingProfile = true;
    _safeNotify();
    try {
      final fresh = await _profileRepo.fetchProfile();
      await _persistUser(fresh);
    } catch (_) {
      if (!silent) rethrow;
    } finally {
      _isRefreshingProfile = false;
      _safeNotify();
    }
  }

  Future<void> updateProfile({
    required String name,
    String? specialty,
    String? description,
  }) async {
    final updated = await _profileRepo.updateProfile(
      name: name,
      specialty: specialty,
      description: description,
    );
    await _persistUser(updated);
  }

  Future<void> changePassword({
    required String password,
    required String passwordConfirmation,
  }) async {
    final currentName = _user?.name.trim();
    final updated = await _profileRepo.updateProfile(
      name: (currentName != null && currentName.isNotEmpty)
          ? currentName
          : 'Пользователь',
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    await _persistUser(updated);
  }

  Future<void> sendDeleteOtp() => _profileRepo.sendDeleteOtp();

  Future<void> deleteAccount({required String otp}) async {
    await _profileRepo.deleteAccount(otp: otp);
    await _clearLocalSession();
  }

  Future<List<SessionInfo>> fetchSessions() => _profileRepo.fetchSessions();

  Future<void> terminateSession(String id) => _profileRepo.terminateSession(id);

  Future<void> terminateOtherSessions() =>
      _profileRepo.terminateOtherSessions();

  Future<void> logout() async {
    await _authRepo.logout(deviceToken: readDeviceToken?.call());
    await _clearLocalSession();
  }

  Future<void> handleSessionExpired() async {
    await _clearLocalSession();
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _user = null;
    _status = AuthStatus.unauthenticated;
    _clearLockout();
    await _storage.clearToken();
    await _storage.clearProfileJson();
    _safeNotify();
  }

  void _startLockout(String phone, int seconds) {
    _lockoutTimer?.cancel();
    _lockoutUntil = DateTime.now().add(Duration(seconds: seconds));
    _lockout = LoginLockout(phone: phone, secondsLeft: seconds);
    _safeNotify();

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = _lockout;
      final until = _lockoutUntil;
      if (current == null || until == null) {
        _clearLockout();
        return;
      }
      final byClock = (until.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      final left = math.min(current.secondsLeft - 1, byClock);
      if (left <= 0) {
        _clearLockout();
      } else {
        _lockout = LoginLockout(phone: current.phone, secondsLeft: left);
        _safeNotify();
      }
    });
  }

  void _clearLockout() {
    _lockoutTimer?.cancel();
    _lockoutTimer = null;
    _lockoutUntil = null;
    if (_lockout != null) {
      _lockout = null;
      _safeNotify();
    }
  }
}
