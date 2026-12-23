import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sabt/core/notifications/push_notification_service.dart';

class _FakePushTransport implements PushTransport {
  _FakePushTransport();

  final String? initialToken = 'fcm-token-1';
  final refreshController = StreamController<String>.broadcast();
  final foregroundController =
      StreamController<PushNotificationPayload>.broadcast();
  final openedController =
      StreamController<PushNotificationPayload>.broadcast();

  PushNotificationPayload? initialMessage;
  int permissionRequests = 0;
  int deleteTokenCalls = 0;
  void Function(PushNotificationPayload payload)? _foregroundTap;

  @override
  bool get isSupported => true;

  @override
  Future<void> initialize({
    required void Function(PushNotificationPayload payload) onForegroundTap,
  }) async {
    _foregroundTap = onForegroundTap;
  }

  void simulateForegroundTap(PushNotificationPayload payload) =>
      _foregroundTap?.call(payload);

  @override
  Future<void> requestPermission() async => permissionRequests++;

  @override
  Future<String?> getToken() async => initialToken;

  @override
  Future<void> deleteToken() async => deleteTokenCalls++;

  @override
  Stream<String> get onTokenRefresh => refreshController.stream;

  @override
  Stream<PushNotificationPayload> get onForegroundMessage =>
      foregroundController.stream;

  @override
  Stream<PushNotificationPayload> get onMessageOpenedApp =>
      openedController.stream;

  @override
  Future<PushNotificationPayload?> getInitialMessage() async => initialMessage;

  Future<void> close() async {
    await refreshController.close();
    await foregroundController.close();
    await openedController.close();
  }
}

void main() {
  test(
    'PushNotificationPayload parses valid dates and ignores invalid ones',
    () {
      final valid = PushNotificationPayload.fromMap({
        'type': 'new_appointment',
        'appointmentId': 'appt-42',
        'appointmentDate': '2026-12-23',
        'appointmentTime': '11:30',
      });
      expect(valid.type, 'new_appointment');
      expect(valid.appointmentId, 'appt-42');
      expect(valid.parsedAppointmentDate, DateTime(2026, 12, 23));

      final invalid = PushNotificationPayload.fromMap({
        'appointmentDate': '2026-02-31',
      });
      expect(invalid.parsedAppointmentDate, isNull);

      final empty = PushNotificationPayload.fromMap(const {});
      expect(empty.appointmentId, isNull);
      expect(empty.parsedAppointmentDate, isNull);
    },
  );

  test('syncForUser registers token once per user, handles refresh, and clears on logout', () async {
    final postedTokens = <String>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://api.sabt.tj/api'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/dashboard/profile/store-fcm-token');
          final data = options.data as Map<String, dynamic>;
          postedTokens.add(data['token'] as String);
          handler.resolve(Response(requestOptions: options, statusCode: 204));
        },
      ),
    );

    final transport = _FakePushTransport();
    final service = PushNotificationService(
      dio: dio,
      transport: transport,
      retryDelay: Duration.zero,
    );
    addTearDown(() async {
      await service.dispose();
      await transport.close();
    });

    final first = await service.syncForUser('emp-1');
    final duplicate = await service.syncForUser('emp-1');
    expect(first, isTrue);
    expect(duplicate, isTrue);
    expect(postedTokens, ['fcm-token-1']);
    expect(service.currentToken, 'fcm-token-1');

    transport.refreshController.add('fcm-token-2');
    await pumpEventQueue();
    expect(postedTokens, ['fcm-token-1', 'fcm-token-2']);
    expect(service.currentToken, 'fcm-token-2');

    await service.clearSession();
    expect(transport.deleteTokenCalls, 1);
    expect(service.currentToken, isNull);

    // После выхода новый пользователь должен снова отправить токен.
    await service.syncForUser('emp-2');
    expect(postedTokens, ['fcm-token-1', 'fcm-token-2', 'fcm-token-1']);
  });

  test('delivers foreground, opened, initial and local-tap events', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.sabt.tj/api'));
    final transport = _FakePushTransport()
      ..initialMessage = PushNotificationPayload.fromMap({
        'appointmentDate': '2026-12-24',
      });
    final service = PushNotificationService(
      dio: dio,
      transport: transport,
      retryDelay: Duration.zero,
    );
    addTearDown(() async {
      await service.dispose();
      await transport.close();
    });

    final foregroundEvents = <PushNotificationPayload>[];
    final openedEvents = <PushNotificationPayload>[];
    service.onForegroundMessage = foregroundEvents.add;
    service.onNotificationOpened = openedEvents.add;

    await service.initialize();
    expect(openedEvents.single.parsedAppointmentDate, DateTime(2026, 12, 24));

    transport.foregroundController.add(
      PushNotificationPayload.fromMap({'type': 'new_appointment'}),
    );
    transport.openedController.add(
      PushNotificationPayload.fromMap({'appointmentDate': '2026-12-25'}),
    );
    await pumpEventQueue();
    transport.simulateForegroundTap(
      PushNotificationPayload.fromMap({'appointmentDate': '2026-12-26'}),
    );
    await pumpEventQueue();

    expect(foregroundEvents.length, 1);
    expect(openedEvents.map((e) => e.parsedAppointmentDate), [
      DateTime(2026, 12, 24),
      DateTime(2026, 12, 25),
      DateTime(2026, 12, 26),
    ]);
  });
}
