import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/sabt_app.dart';
import 'package:sabt/core/l10n/locale_storage.dart';
import 'package:sabt/core/network/sabt_api_client.dart';
import 'package:sabt/core/storage/token_storage.dart';
import 'package:sabt/data/repositories/auth_repository.dart';
import 'package:sabt/data/repositories/profile_repository.dart';
import 'package:sabt/data/repositories/studio_api_repository.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

import 'support/fake_sabt_backend.dart';

void main() {
  test(
    'LocaleController loads and persists Tajik language selection',
    () async {
      final storage = InMemoryLocaleStorage(initialLanguage: AppLanguage.tg);
      final controller = LocaleController(storage: storage);
      addTearDown(controller.dispose);

      expect(controller.language, AppLanguage.ru);
      await controller.load();
      expect(controller.language, AppLanguage.tg);
      expect(controller.locale, const Locale('tg'));

      await controller.setLanguage(AppLanguage.ru);
      expect(controller.language, AppLanguage.ru);
      expect(await storage.readLanguage(), AppLanguage.ru);

      expect(AppLanguage.fromCode('tg'), AppLanguage.tg);
      expect(AppLanguage.fromCode('TG'), AppLanguage.tg);
      expect(AppLanguage.fromCode('ru'), AppLanguage.ru);
      expect(AppLanguage.fromCode(null), AppLanguage.ru);
      expect(AppLanguage.fromCode('en'), AppLanguage.ru);
    },
  );

  testWidgets(
    'MoreScreen displays Sabt-styled language icon and switches RU <-> TG live',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeSabtBackend();
      final dio = backend.createDio();
      final apiClient = SabtApiClient(dio: dio, readToken: () => 'test-token');
      final user = UserProfile.fromJson(backend.userJson);

      final auth = AuthController(
        tokenStorage: InMemoryTokenStorage(
          initialToken: 'test-token',
          initialProfileJson: jsonEncode(user.toJson()),
        ),
        apiClient: apiClient,
        authRepository: AuthRepository(dio: apiClient.dio),
        profileRepository: ProfileRepository(dio: apiClient.dio),
      );
      await auth.initialize(refreshInBackground: false);
      addTearDown(auth.dispose);

      final vm = StudioViewModel(
        repository: StudioApiRepository(dio: apiClient.dio),
        clockNow: DateTime(2026, 12, 3),
      );
      addTearDown(vm.dispose);

      final storage = InMemoryLocaleStorage();
      final localeController = LocaleController(storage: storage);
      addTearDown(localeController.dispose);

      await tester.pumpWidget(
        SabtApp(
          authController: auth,
          viewModel: vm,
          localeController: localeController,
        ),
      );
      await tester.pumpAndSettle();

      // Starts in Russian (tab 0 active shows 'Записи', tab 1 is exposed via semantics 'Ещё')
      expect(find.text('Чт, 3 декабря'), findsOneWidget);
      expect(find.text('Записи'), findsOneWidget);
      expect(find.bySemanticsLabel('Ещё'), findsOneWidget);

      // Navigate to More tab
      await tester.tap(find.bySemanticsLabel('Ещё'), warnIfMissed: false);
      await tester.pumpAndSettle();

      // Scroll down to reveal Application / Language row
      await tester.scrollUntilVisible(
        find.text('Язык'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();

      expect(find.text('ПРИЛОЖЕНИЕ'), findsOneWidget);
      expect(find.text('Язык'), findsOneWidget);
      expect(find.text('Русский'), findsOneWidget);

      // Verify Sabt-styled squircle icon badge for Language
      final badgeFinder = find.byWidgetPredicate(
        (w) =>
            w is SabtIconBadge &&
            w.icon == AppIcons.language &&
            w.tone == SabtIconTone.sky,
      );
      expect(badgeFinder, findsOneWidget);

      // Open Language picker sheet and select Tajik
      await tester.tap(find.text('Язык'));
      await tester.pumpAndSettle();

      expect(find.text('Язык приложения'), findsOneWidget);
      expect(find.text('Тоҷикӣ'), findsOneWidget);

      await tester.tap(find.text('Тоҷикӣ'));
      await tester.pumpAndSettle();

      expect(localeController.language, AppLanguage.tg);
      expect(await storage.readLanguage(), AppLanguage.tg);
      expect(find.text('Забон иваз шуд: Тоҷикӣ'), findsOneWidget);

      // Verify More screen & bottom nav updated immediately to Tajik
      expect(find.text('БАРНОМА'), findsOneWidget);
      expect(find.text('Забон'), findsOneWidget);
      expect(find.text('Тоҷикӣ'), findsOneWidget);
      expect(find.text('ТАНЗИМОТИ КОР'), findsOneWidget);
      expect(find.text('Хизматрасониҳо ва нархҳо'), findsOneWidget);
      expect(find.text('Ҷадвали корӣ'), findsOneWidget);
      expect(find.bySemanticsLabel('Сабтҳо'), findsOneWidget);
      expect(find.text('Бештар'), findsOneWidget);
      expect(find.text('Сабт'), findsOneWidget);

      // Switch to Schedule tab and check Tajik dates, filters, and appointment statuses
      await tester.tap(find.bySemanticsLabel('Сабтҳо'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Пш, 3 декабр'), findsOneWidget);
      expect(find.text('Вақтҳои холӣ'), findsOneWidget);
      expect(find.text('Ҳама'), findsOneWidget);
      expect(find.text('+ Сабт кардан'), findsWidgets);

      await tester.tap(find.text('Ҳама'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сиёвуш Каримов'));
      await tester.pumpAndSettle();

      expect(find.text('Тафсилоти сабт'), findsOneWidget);
      final detailSheet = find.byType(SabtSheet);
      expect(
        find.descendant(of: detailSheet, matching: find.text('Дар интизорӣ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailSheet, matching: find.text('Иҷро шуд')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailSheet, matching: find.text('Бекор шуд')),
        findsOneWidget,
      );

      // Close detail sheet and switch back to Russian
      await tester.tap(find.bySemanticsLabel('Пӯшидан'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Бештар'), warnIfMissed: false);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Забон'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Забон'));
      await tester.pumpAndSettle();
      expect(find.text('Забони барнома'), findsOneWidget);

      await tester.tap(find.text('Русский'));
      await tester.pumpAndSettle();

      expect(localeController.language, AppLanguage.ru);
      expect(find.text('Язык'), findsOneWidget);
      expect(find.bySemanticsLabel('Записи'), findsOneWidget);
      expect(find.text('Ещё'), findsOneWidget);
    },
  );

  testWidgets(
    'Login screen renders cleanly in Tajik without missing Material/Cupertino locale errors',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeSabtBackend();
      final dio = backend.createDio();
      final apiClient = SabtApiClient(dio: dio, readToken: () => null);
      final auth = AuthController(
        tokenStorage: InMemoryTokenStorage(),
        apiClient: apiClient,
        authRepository: AuthRepository(dio: apiClient.dio),
        profileRepository: ProfileRepository(dio: apiClient.dio),
      );
      await auth.initialize(refreshInBackground: false);
      addTearDown(auth.dispose);

      final localeController = LocaleController(
        storage: InMemoryLocaleStorage(initialLanguage: AppLanguage.tg),
        initialLanguage: AppLanguage.tg,
      );
      addTearDown(localeController.dispose);

      await tester.pumpWidget(
        SabtApp(authController: auth, localeController: localeController),
      );
      await tester.pumpAndSettle();

      expect(find.text('Вуруд ба кабинети шахсӣ'), findsOneWidget);
      expect(find.text('Рақами телефон'), findsOneWidget);
      expect(find.text('Рамз'), findsOneWidget);
      expect(find.text('Рамзро фаромӯш кардед?'), findsOneWidget);
      expect(find.text('Ворид шудан'), findsOneWidget);
      expect(find.text('Эҷоди кабинет бо рақам'), findsOneWidget);
    },
  );
}
