import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:sabt/app/sabt_app.dart';
import 'package:sabt/core/network/sabt_api_client.dart';
import 'package:sabt/core/storage/token_storage.dart';
import 'package:sabt/core/storage/welcome_storage.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/auth/ui/login_screen.dart';
import 'package:sabt/ui/features/auth/ui/register_screen.dart';
import 'package:sabt/ui/features/auth/ui/welcome_screen.dart';
import 'package:sabt/ui/features/auth/ui/widgets/welcome_dial.dart';
import 'package:sabt/ui/kit/kit.dart';

import 'support/fake_sabt_backend.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> launch(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SabtApp());
    await tester.pumpAndSettle();
  }

  /// Доигрывает 620ms переход раскрытия без бесконечного ожидания орбиты.
  Future<void> finishReveal(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets(
    'First-time guest can sign in directly and skip future welcomes',
    (tester) async {
      await launch(tester);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(
        find.text('Создать кабинет по номеру').hitTestable(),
        findsNothing,
      );

      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const SabtApp());
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping the swipe hint reveals the booking and keeps login available',
    (tester) async {
      await launch(tester);
      final hint = find.semantics.byLabel(AppStrings.ru.welcomeGesture);
      final createAccount = find.semantics.byLabel(
        AppStrings.ru.createAccountByPhone,
      );
      expect(hint, findsOne);
      expect(createAccount, findsNothing);
      await tester.tap(find.text(AppStrings.ru.welcomeGesture));
      await finishReveal(tester);
      expect(
        find.text(AppStrings.ru.welcomeTitle).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.ru.loginButton).hitTestable(),
        findsOneWidget,
      );
      expect(hint, findsNothing);
      expect(createAccount, findsOne);
    },
  );

  testWidgets(
    'Service stickers drift slowly around the dial after reveal and stay still with reduced motion',
    (tester) async {
      await launch(tester);
      await tester.tap(find.byType(WelcomeDial));
      await finishReveal(tester);

      final firstSticker = find.byType(PhosphorIcon).first;
      final before = tester.getCenter(firstSticker);
      await tester.pump(const Duration(seconds: 2));
      final after = tester.getCenter(firstSticker);
      final delta = (after - before).distance;
      // Медленное орбитальное движение: заметно за 2 секунды, но не быстрое.
      expect(delta, greaterThan(15));
      expect(delta, lessThan(80));

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      final paused = tester.getCenter(firstSticker);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getCenter(firstSticker), paused);
    },
  );

  testWidgets(
    'Short drags spring back, swiping up opens registration without API calls',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final backend = FakeSabtBackend();
      final auth = AuthController(
        tokenStorage: InMemoryTokenStorage(),
        apiClient: SabtApiClient(
          dio: backend.createDio(),
          readToken: () => null,
        ),
      );
      addTearDown(auth.dispose);
      await tester.pumpWidget(SabtApp(authController: auth));
      await tester.pumpAndSettle();

      final dial = find.byType(WelcomeDial);
      final register = find
          .text(AppStrings.ru.createAccountByPhone)
          .hitTestable();
      await tester.drag(dial, const Offset(0, -32));
      await tester.pumpAndSettle();
      expect(register, findsNothing);
      expect(await WelcomeStorage.shouldShow(), isTrue);

      await tester.drag(dial, const Offset(0, -160));
      await finishReveal(tester);
      expect(register, findsOneWidget);
      await tester.tap(register);
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(backend.calls, isEmpty);

      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await WelcomeStorage.shouldShow(), isFalse);
    },
  );

  testWidgets(
    'Language can change before login, tap reveals the example in Tajik',
    (tester) async {
      await launch(tester, size: const Size(320, 568));
      await tester.tap(find.text('RU'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Тоҷикӣ'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tg.welcomeIntro), findsOneWidget);

      await tester.tap(find.byType(WelcomeDial));
      await finishReveal(tester);
      expect(
        find.text(AppStrings.tg.welcomeTitle).hitTestable(),
        findsOneWidget,
      );
      expect(find.text(AppStrings.tg.welcomeService), findsOneWidget);
      await tester.tap(find.text(AppStrings.tg.loginButton));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tg.loginTitle), findsOneWidget);
    },
  );

  testWidgets('Reduced motion exposes the final actions without a gesture', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, size: const Size(320, 568));
    final register = find.text(AppStrings.ru.createAccountByPhone);
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    expect(register.hitTestable(), findsOneWidget);
    expect(find.semantics.byLabel(AppStrings.ru.welcomeGesture), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Restoring an existing session bypasses welcome even after logout',
    (tester) async {
      final auth = AuthController(
        tokenStorage: InMemoryTokenStorage(initialToken: 'test'),
      );
      addTearDown(auth.dispose);
      await auth.initialize(refreshInBackground: false);
      await tester.pumpWidget(SabtApp(authController: auth));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsNothing);
      await auth.handleSessionExpired();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await WelcomeStorage.shouldShow(), isFalse);
    },
  );

  testWidgets('Welcome states satisfy accessibility guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await launch(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text(AppStrings.ru.welcomeGesture));
      await finishReveal(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    } finally {
      handle.dispose();
    }
  });
}
