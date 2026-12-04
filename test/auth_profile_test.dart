import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/app/sabt_lite_app.dart';
import 'package:sabt_lite/core/network/device_name_service.dart';
import 'package:sabt_lite/core/network/sabt_api_client.dart';
import 'package:sabt_lite/core/storage/token_storage.dart';
import 'package:sabt_lite/data/repositories/auth_repository.dart';
import 'package:sabt_lite/data/repositories/profile_repository.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

import 'support/fake_sabt_backend.dart';

class _RegisterStubAdapter implements HttpClientAdapter {
  _RegisterStubAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  testWidgets(
    'Unauthenticated user logs in via Sabt API, loads live studio data, edits profile, and logs out',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeSabtBackend();
      final dio = backend.createDio();
      final storage = InMemoryTokenStorage();
      final apiClient = SabtApiClient(dio: dio, readToken: () => null);
      final auth = AuthController(
        tokenStorage: storage,
        apiClient: apiClient,
        authRepository: AuthRepository(
          dio: apiClient.dio,
          deviceNameService: const DeviceNameService(
            fixedName: 'Test Phone (Android)',
          ),
        ),
        profileRepository: ProfileRepository(dio: apiClient.dio),
      );
      addTearDown(auth.dispose);

      await tester.pumpWidget(SabtLiteApp(authController: auth));
      await tester.pumpAndSettle();

      // 1. Starts on Login screen with Sabt logo
      expect(find.byType(SabtLogo), findsOneWidget);
      expect(find.text('sabt. Lite'), findsNothing);
      expect(find.text('Вход в личный кабинет'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, '123 45 67 89'),
        '935124018',
      );
      expect(find.text('935 12 40 18'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Введите пароль'),
        'secret123',
      );
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();

      // 2. Signed in -> real company name synced + Sanctum token persisted + live DB endpoints fetched
      expect(await storage.readToken(), 'sanctum-token-123');
      expect(find.text('Студия Сабт'), findsOneWidget);
      expect(
        backend.calls,
        containsAll([
          'POST /dashboard/auth/login-by-password',
          'GET /mobile/appointments',
          'GET /mobile/v2/analytics',
          'GET /mobile/services',
          'GET /mobile/employees/emp-1',
        ]),
      );

      // 3. Open More -> Profile -> Edit Profile
      await tester.tap(find.bySemanticsLabel('Ещё'));
      await tester.pumpAndSettle();
      expect(find.text('sabt.tj/sabt-real'), findsOneWidget);

      await tester.tap(find.text('Фарзод Сафаров'));
      await tester.pumpAndSettle();
      expect(find.text('Профиль'), findsOneWidget);

      await tester.tap(find.text('Изменить профиль'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Введите имя'),
        'Фарзод Обновлённый',
      );
      await tester.tap(find.text('Сохранить изменения'));
      await tester.pumpAndSettle();
      expect(find.text('Фарзод Обновлённый'), findsOneWidget);

      // 4. Open Active Sessions
      await tester.tap(find.text('Активные сессии'));
      await tester.pumpAndSettle();
      expect(find.text('iPhone 15 Pro (iOS)'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();

      // 4b. Open Privacy Policy sheet (App Store Guideline 5.1.1(i))
      await tester.scrollUntilVisible(
        find.text('Политика конфиденциальности'),
        200,
      );
      await tester.tap(find.text('Политика конфиденциальности'));
      await tester.pumpAndSettle();
      expect(find.text('https://sabt.tj/privacy'), findsOneWidget);
      await tester.tap(find.text('Понятно'));
      await tester.pumpAndSettle();

      // 5. Logout returns to Login screen and clears token
      await tester.ensureVisible(find.text('Выйти из аккаунта'));
      await tester.tap(find.text('Выйти из аккаунта'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();

      expect(await storage.readToken(), isNull);
      expect(find.text('Вход в личный кабинет'), findsOneWidget);
      expect(
        backend.calls,
        containsAll([
          'POST /mobile/profile',
          'GET /mobile/profile/sessions',
          'GET /dashboard/profile/logout',
        ]),
      );
    },
  );

  test('Simple SMS registration calls send-otp, verify-phone, register and persists token', () async {
    final calls = <String>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://api.sabt.tj/api'))
      ..httpClientAdapter = _RegisterStubAdapter((options) {
        calls.add('${options.method} ${options.path}');
        if (options.path == '/mobile/auth/send-otp') {
          return _jsonResponse({'message': 'Код подтверждения отправлен'});
        }
        if (options.path == '/mobile/auth/verify-phone') {
          return _jsonResponse({'data': true});
        }
        if (options.path == '/mobile/auth/register') {
          return _jsonResponse({
            'access_token': 'new-user-token',
            'user': {
              'id': 'emp-new',
              'name': 'Сиёвуш',
              'phone': '+992901112233',
              'company': {
                'id': 'comp-new',
                'name': 'Барбер «Салом»',
                'slug': 'salom',
              },
              'role': {'id': 1, 'name': 'superAdmin'},
              'isSuperAdmin': true,
            },
          });
        }
        return _jsonResponse({'message': 'unexpected'}, statusCode: 400);
      });

    final storage = InMemoryTokenStorage();
    final auth = AuthController(
      tokenStorage: storage,
      authRepository: AuthRepository(dio: dio),
      profileRepository: ProfileRepository(dio: dio),
    );
    addTearDown(auth.dispose);

    await auth.initialize(refreshInBackground: false);
    expect(auth.status, AuthStatus.unauthenticated);

    await auth.sendRegisterOtp(phone: '+992901112233');
    await auth.completeSimpleRegistration(
      name: 'Сиёвуш',
      phone: '+992901112233',
      otp: '1234',
      companyName: 'Барбер «Салом»',
    );

    expect(auth.isAuthenticated, isTrue);
    expect(await storage.readToken(), 'new-user-token');
    expect(auth.user?.company.name, 'Барбер «Салом»');
    expect(calls, [
      'POST /mobile/auth/send-otp',
      'POST /mobile/auth/verify-phone',
      'POST /mobile/auth/register',
    ]);
  });
}
