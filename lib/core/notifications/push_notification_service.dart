import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sabt/firebase_options.dart';

/// Идентификатор Android-канала push-уведомлений (совпадает с AndroidManifest.xml).
const sabtPushChannelId = 'high_importance_channel';

/// Top-level обработчик фоновых сообщений FCM (вызывается в отдельном isolate).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {
    // Фоновый isolate может стартовать без инициализации на неподдерживаемых средах.
  }
}

/// Безопасная инициализация Firebase Core до первого кадра приложения.
/// Возвращает `true`, если Firebase успешно готов к работе.
Future<bool> initializeSabtFirebase() async {
  if (kIsWeb) return false;
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    return true;
  } catch (error) {
    debugPrint('⚠️ Firebase init skipped: $error');
    return false;
  }
}

/// Нормализованные данные входящего push-уведомления Sabt.
@immutable
class PushNotificationPayload {
  const PushNotificationPayload({
    this.type,
    this.appointmentId,
    this.appointmentDate,
    this.appointmentTime,
    this.messageId,
    this.raw = const {},
  });

  final String? type;
  final String? appointmentId;
  final String? appointmentDate;
  final String? appointmentTime;
  final String? messageId;
  final Map<String, dynamic> raw;

  /// Дата записи из поля `appointmentDate` (`YYYY-MM-DD`), если она валидна.
  DateTime? get parsedAppointmentDate {
    final value = appointmentDate?.trim();
    if (value == null || value.isEmpty) return null;
    final parts = value.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    if (date.year != y || date.month != m || date.day != d) return null;
    return date;
  }

  factory PushNotificationPayload.fromMap(Map<String, dynamic> map) {
    String? nonEmpty(Object? value) {
      final s = value?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return PushNotificationPayload(
      type: nonEmpty(map['type']),
      appointmentId: nonEmpty(map['appointmentId']),
      appointmentDate: nonEmpty(map['appointmentDate']),
      appointmentTime: nonEmpty(map['appointmentTime']),
      messageId: nonEmpty(map['messageId']),
      raw: Map<String, dynamic>.unmodifiable(map),
    );
  }
}

/// Абстракция над FCM + локальными уведомлениями для unit-тестов.
abstract interface class PushTransport {
  bool get isSupported;
  Future<void> initialize({
    required void Function(PushNotificationPayload payload) onForegroundTap,
  });
  Future<void> requestPermission();
  Future<String?> getToken();
  Future<void> deleteToken();
  Stream<String> get onTokenRefresh;
  Stream<PushNotificationPayload> get onForegroundMessage;
  Stream<PushNotificationPayload> get onMessageOpenedApp;
  Future<PushNotificationPayload?> getInitialMessage();
}

/// Сервис push-уведомлений Sabt (FCM + foreground-показ на Android).
///
/// Привязан к `POST /dashboard/profile/store-fcm-token` бэкенда Sabt —
/// полностью совместим с текущей серверной таблицей `fcmTokens` и не затрагивает
/// приложение Sabt Business.
class PushNotificationService {
  PushNotificationService({
    required this._dio,
    PushTransport? transport,
    this.retryDelay = const Duration(seconds: 2),
    this.maxTokenAttempts = 4,
  }) : _transport = transport ?? _FirebasePushTransport();

  final Dio _dio;
  final PushTransport _transport;
  final Duration retryDelay;
  final int maxTokenAttempts;

  StreamSubscription<String>? _refreshSub;
  StreamSubscription<PushNotificationPayload>? _foregroundSub;
  StreamSubscription<PushNotificationPayload>? _openedSub;

  bool _initialized = false;
  bool _disposed = false;
  int _generation = 0;

  String? _activeUserId;
  String? _currentToken;
  String? _lastSyncedUserId;
  String? _lastSyncedToken;

  void Function(PushNotificationPayload payload)? onForegroundMessage;
  void Function(PushNotificationPayload payload)? onNotificationOpened;

  String? get currentToken => _currentToken;

  /// Инициализирует слушатели пушей один раз (безопасно no-op вне Android/iOS).
  Future<void> initialize() async {
    if (_initialized || _disposed || !_transport.isSupported) return;
    _initialized = true;

    try {
      await _transport.initialize(
        onForegroundTap: (payload) => onNotificationOpened?.call(payload),
      );
      _foregroundSub = _transport.onForegroundMessage.listen(
        (payload) => onForegroundMessage?.call(payload),
      );
      _openedSub = _transport.onMessageOpenedApp.listen(
        (payload) => onNotificationOpened?.call(payload),
      );

      final initial = await _transport.getInitialMessage();
      if (initial != null && !_disposed) {
        onNotificationOpened?.call(initial);
      }
    } catch (error) {
      debugPrint('⚠️ Push initialize skipped: $error');
    }
  }

  /// Запрашивает разрешение и синхронизирует FCM-токен авторизованного пользователя.
  Future<bool> syncForUser(String userId) async {
    if (_disposed || !_transport.isSupported || userId.isEmpty) return false;
    final generation = ++_generation;
    _activeUserId = userId;

    await initialize();
    if (_disposed || generation != _generation) return false;

    try {
      await _transport.requestPermission();
    } catch (_) {
      // Отказ или сбой запроса прав не должен блокировать приложение.
    }

    _ensureTokenRefreshListener();
    return _sendTokenWithRetries(userId: userId, generation: generation);
  }

  /// Вызывается при выходе или истечении сессии: снимает подписки и чистит токен.
  Future<void> clearSession({bool deleteRemoteToken = true}) async {
    _generation++;
    _activeUserId = null;
    _lastSyncedUserId = null;
    _lastSyncedToken = null;
    _currentToken = null;

    await _refreshSub?.cancel();
    _refreshSub = null;

    if (deleteRemoteToken && _transport.isSupported) {
      try {
        await _transport.deleteToken();
      } catch (error) {
        debugPrint('⚠️ FCM deleteToken failed: $error');
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    await _refreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
    _refreshSub = null;
    _foregroundSub = null;
    _openedSub = null;
  }

  void _ensureTokenRefreshListener() {
    if (_refreshSub != null) return;
    _refreshSub = _transport.onTokenRefresh.listen((newToken) {
      final userId = _activeUserId;
      if (_disposed || userId == null || newToken.isEmpty) return;
      _currentToken = newToken;
      unawaited(
        _uploadToken(userId: userId, token: newToken, generation: _generation),
      );
    });
  }

  Future<bool> _sendTokenWithRetries({
    required String userId,
    required int generation,
  }) async {
    for (var attempt = 1; attempt <= maxTokenAttempts; attempt++) {
      if (_disposed || generation != _generation) return false;

      final token = await _safeGetToken();
      if (_disposed || generation != _generation) return false;

      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        final sent = await _uploadToken(
          userId: userId,
          token: token,
          generation: generation,
        );
        if (sent) return true;
      }

      if (attempt < maxTokenAttempts && retryDelay > Duration.zero) {
        await Future<void>.delayed(retryDelay);
      }
    }
    return false;
  }

  Future<String?> _safeGetToken() async {
    try {
      return await _transport.getToken();
    } catch (error) {
      debugPrint('⚠️ FCM getToken failed: $error');
      return null;
    }
  }

  Future<bool> _uploadToken({
    required String userId,
    required String token,
    required int generation,
  }) async {
    if (_lastSyncedUserId == userId && _lastSyncedToken == token) {
      return true;
    }
    try {
      await _dio.post<dynamic>(
        '/dashboard/profile/store-fcm-token',
        data: {'token': token},
      );
      if (!_disposed && generation == _generation) {
        _lastSyncedUserId = userId;
        _lastSyncedToken = token;
      }
      return true;
    } on DioException catch (error) {
      debugPrint('⚠️ store-fcm-token failed: ${error.message}');
      return false;
    } catch (error) {
      debugPrint('⚠️ store-fcm-token unexpected error: $error');
      return false;
    }
  }
}

class _FirebasePushTransport implements PushTransport {
  static const _androidChannel = AndroidNotificationChannel(
    sabtPushChannelId,
    'Важные уведомления',
    description: 'Уведомления о новых, изменённых и отменённых записях',
    importance: Importance.high,
  );

  final _local = FlutterLocalNotificationsPlugin();
  final _foregroundController =
      StreamController<PushNotificationPayload>.broadcast();
  final _openedController =
      StreamController<PushNotificationPayload>.broadcast();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  bool get isSupported {
    if (kIsWeb || Firebase.apps.isEmpty) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<void> initialize({
    required void Function(PushNotificationPayload payload) onForegroundTap,
  }) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_sabt'),
      );
      await _local.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final raw = response.payload;
          if (raw == null || raw.isEmpty) return;
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map) {
              onForegroundTap(
                PushNotificationPayload.fromMap(
                  Map<String, dynamic>.from(decoded),
                ),
              );
            }
          } catch (_) {
            onForegroundTap(const PushNotificationPayload());
          }
        },
      );

      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(_androidChannel);
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    FirebaseMessaging.onMessage.listen((message) {
      final payload = PushNotificationPayload.fromMap(message.data);
      _foregroundController.add(payload);
      if (defaultTargetPlatform == TargetPlatform.android) {
        unawaited(_showAndroidForeground(message));
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _openedController.add(PushNotificationPayload.fromMap(message.data));
    });
  }

  Future<void> _showAndroidForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        sabtPushChannelId,
        'Важные уведомления',
        channelDescription:
            'Уведомления о новых, изменённых и отменённых записях',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_stat_sabt',
        color: Color(0xFF574A9C),
      ),
    );
    await _local.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: details,
      payload: jsonEncode(message.data),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  @override
  Future<String?> getToken() async {
    await _messaging.setAutoInitEnabled(true);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final apns = await _waitForApnsToken();
      if (apns == null) return null;
    }
    // Бэкенд Sabt (`fcmTokens` / `NotificationChannels\Fcm`) отправляет пуши
    // по классическому FCM token, а не по Firebase Installation ID (FID).
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  Future<String?> _waitForApnsToken() async {
    final watch = Stopwatch()..start();
    const timeout = Duration(seconds: 12);
    const step = Duration(milliseconds: 400);
    while (watch.elapsed < timeout) {
      final token = await _messaging.getAPNSToken();
      if (token != null && token.isNotEmpty) return token;
      await Future<void>.delayed(step);
    }
    return null;
  }

  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushNotificationPayload> get onForegroundMessage =>
      _foregroundController.stream;

  @override
  Stream<PushNotificationPayload> get onMessageOpenedApp =>
      _openedController.stream;

  @override
  Future<PushNotificationPayload?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    if (message == null) return null;
    return PushNotificationPayload.fromMap(message.data);
  }
}
