import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/sabt_app.dart';
import 'package:sabt/core/network/device_name_service.dart';
import 'package:sabt/core/network/sabt_api_client.dart';
import 'package:sabt/core/storage/token_storage.dart';
import 'package:sabt/data/repositories/auth_repository.dart';
import 'package:sabt/data/repositories/profile_repository.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/kit/kit.dart';

import 'support/fake_sabt_backend.dart';
import 'support/returning_guest.dart';

void main() {
  setUp(mockReturningGuest);

  AuthController createUnauthenticatedController() {
    final backend = FakeSabtBackend();
    final dio = backend.createDio();
    final apiClient = SabtApiClient(dio: dio, readToken: () => null);
    return AuthController(
      tokenStorage: InMemoryTokenStorage(),
      apiClient: apiClient,
      authRepository: AuthRepository(
        dio: apiClient.dio,
        deviceNameService: const DeviceNameService(
          fixedName: 'Test Phone (Android)',
        ),
      ),
      profileRepository: ProfileRepository(dio: apiClient.dio),
    );
  }

  testWidgets(
    'Variant A auth screens render branded header, animate cleanly, and navigate between Login, Register, and Reset',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final auth = createUnauthenticatedController();
      addTearDown(auth.dispose);

      await tester.pumpWidget(SabtApp(authController: auth));
      await tester.pumpAndSettle();

      // 1. Login screen renders centered white logo in clean branded header + form hierarchy
      final logo = tester.widget<SabtLogo>(find.byType(SabtLogo));
      expect(logo.onDark, isTrue);
      expect(tester.getCenter(find.byType(SabtLogo)).dx, closeTo(180, 2));
      expect(find.text('Вход в личный кабинет'), findsOneWidget);
      expect(
        find.text('Расписание, клиенты и онлайн-записи вашей студии'),
        findsNothing,
      );
      expect(find.text('Забыли пароль?'), findsOneWidget);
      expect(find.text('Создать кабинет по номеру'), findsOneWidget);

      // 'Забыли пароль?' sits on the same row as 'Пароль' label
      final passwordLabelY = tester.getCenter(find.text('Пароль')).dy;
      final forgotLabelY = tester.getCenter(find.text('Забыли пароль?')).dy;
      expect((passwordLabelY - forgotLabelY).abs(), lessThan(4));

      // Registration CTA is pinned to the bottom half of the screen (no dead void)
      final registerY = tester
          .getCenter(find.text('Создать кабинет по номеру'))
          .dy;
      expect(registerY, greaterThan(620));

      // Validation error triggers shake feedback and settles cleanly
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      expect(find.text('Введите 9 цифр номера после +992'), findsOneWidget);
      expect(find.text('Введите пароль (минимум 6 символов)'), findsOneWidget);

      // Password toggle swaps smoothly
      await tester.tap(find.byTooltip('Показать пароль'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Скрыть пароль'), findsOneWidget);

      // 2. Navigate to Register screen (Variant A 2-step header)
      await tester.tap(find.text('Создать кабинет по номеру'));
      await tester.pumpAndSettle();
      expect(find.text('Быстрая регистрация'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Получить SMS-код'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Вход в личный кабинет'), findsOneWidget);

      // 3. Navigate to Password Reset screen (Variant A 2-step header)
      await tester.tap(find.text('Забыли пароль?'));
      await tester.pumpAndSettle();
      expect(find.text('Восстановление доступа'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Отправить SMS-код'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Вход в личный кабинет'), findsOneWidget);
    },
  );

  testWidgets(
    'Reduced motion skips launch animation and renders login form at full opacity immediately',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      });

      final auth = createUnauthenticatedController();
      addTearDown(auth.dispose);

      await tester.pumpWidget(SabtApp(authController: auth));
      await tester.pump();
      await tester.pump();

      expect(find.text('Вход в личный кабинет'), findsOneWidget);
      final headerOpacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('Вход в личный кабинет'),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(headerOpacity.opacity, 1.0);
    },
  );
}
