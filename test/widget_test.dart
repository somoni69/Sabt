import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/sabt_app.dart';
import 'package:sabt/core/network/sabt_api_client.dart';
import 'package:sabt/core/storage/token_storage.dart';
import 'package:sabt/data/repositories/auth_repository.dart';
import 'package:sabt/data/repositories/profile_repository.dart';
import 'package:sabt/data/repositories/studio_api_repository.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/sabt_sheet.dart';

import 'support/fake_sabt_backend.dart';

void main() {
  Future<FakeSabtBackend> pumpAuthenticatedAtSize(
    WidgetTester tester,
    Size size,
  ) async {
    tester.view.physicalSize = size;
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

    await tester.pumpWidget(SabtApp(authController: auth, viewModel: vm));
    await tester.pumpAndSettle();
    return backend;
  }

  testWidgets(
    'Schedule screen renders live DB day header, appointments, and switches days/filters',
    (WidgetTester tester) async {
      await pumpAuthenticatedAtSize(tester, const Size(390, 844));

      expect(find.text('Чт, 3 декабря'), findsOneWidget);
      expect(find.text('Студия Сабт'), findsOneWidget);

      // Default filter is 'Свободные окна', followed by 'Все'; status filters removed
      expect(find.text('Свободно'), findsWidgets);
      expect(find.text('+ Записать'), findsWidgets);
      expect(find.text('Ожидают'), findsNothing);
      expect(find.text('В процессе'), findsNothing);
      expect(find.text('Выполнены'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Свободные окна')).dx,
        lessThan(tester.getTopLeft(find.text('Все')).dx),
      );

      // Switch to 'Все' filter to inspect appointments
      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();
      expect(find.text('Алишер Рахимов'), findsOneWidget);

      // Switch to Friday (4 декабря)
      await tester.tap(find.text('Пт'));
      await tester.pumpAndSettle();
      expect(find.text('Пт, 4 декабря'), findsOneWidget);
      expect(find.text('Фируз Шарипов'), findsOneWidget);

      // Switch back to Free Slots filter
      await tester.tap(find.text('Свободные окна'));
      await tester.pumpAndSettle();
      expect(find.text('Свободно'), findsWidgets);
      expect(find.text('+ Записать'), findsWidgets);
    },
  );

  testWidgets('1-tap status change and booking creation work against API', (
    WidgetTester tester,
  ) async {
    final backend = await pumpAuthenticatedAtSize(tester, const Size(390, 844));

    // Switch from default 'Свободные окна' to 'Все' to open appointment detail
    await tester.tap(find.text('Все'));
    await tester.pumpAndSettle();

    // Open appointment detail and verify only the 3 allowed statuses are shown
    await tester.tap(find.text('Сиёвуш Каримов'));
    await tester.pumpAndSettle();
    expect(find.text('Детали записи'), findsOneWidget);

    final detailSheet = find.byType(SabtSheet);
    expect(
      find.descendant(of: detailSheet, matching: find.text('В ожидании')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: detailSheet, matching: find.text('Выполнен')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: detailSheet, matching: find.text('Отменён')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: detailSheet, matching: find.text('В процессе')),
      findsNothing,
    );
    expect(
      find.descendant(of: detailSheet, matching: find.text('Не явился')),
      findsNothing,
    );

    await tester.tap(
      find.descendant(of: detailSheet, matching: find.text('Выполнен')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Детали записи'), findsNothing);
    expect(
      backend.calls,
      contains('PATCH /mobile/appointments/appt-2/change-status'),
    );

    // Open New Booking sheet, pick service from selector sheet, pick afternoon slot, and create quick booking
    await tester.tap(find.text('Запись'));
    await tester.pumpAndSettle();
    expect(find.text('Новая запись'), findsOneWidget);
    expect(find.text('Утро'), findsOneWidget);
    expect(find.text('День'), findsOneWidget);
    expect(find.text('Вечер'), findsOneWidget);
    expect(find.text('Нажмите, чтобы выбрать точное время'), findsNothing);

    // Time slots align flush to the left edge without an extra outer container
    final slotLeft = tester.getTopLeft(find.bySemanticsLabel('Время 09:00')).dx;
    final sectionLeft = tester.getTopLeft(find.text('Услуга')).dx;
    expect(slotLeft, closeTo(sectionLeft, 1.0));
    // Busy morning slot (10:00 has an appointment) remains visible as busy rather than disappearing
    expect(find.bySemanticsLabel('Время 10:00, занято'), findsOneWidget);

    await tester.tap(find.text('Мужская стрижка').last);
    await tester.pumpAndSettle();
    expect(find.text('Выберите услугу'), findsOneWidget);
    await tester.tap(find.text('Стрижка + борода').last);
    await tester.pumpAndSettle();
    expect(find.text('Выберите услугу'), findsNothing);
    expect(find.text('120 TJS · 60 мин'), findsOneWidget);

    await tester.tap(find.text('День'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('13:00'));
    await tester.pumpAndSettle();
    expect(find.text('13:00 – 14:00'), findsOneWidget);

    await tester.tap(find.text('Быстрая (без имени)'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Быстрая запись сразу займёт слот 13:00'),
      findsOneWidget,
    );

    await tester.tap(find.text('Создать запись'));
    await tester.pumpAndSettle();
    expect(find.text('Гость (быстрая запись)'), findsOneWidget);
    expect(backend.calls, contains('POST /mobile/appointments'));
  });

  testWidgets(
    'More tab renders live DB profile, weekly chart, services sheet, and work schedule sheet',
    (WidgetTester tester) async {
      await pumpAuthenticatedAtSize(tester, const Size(360, 780));

      // Expanding Label: active tab shows 'Записи', inactive 'Ещё' is icon-only
      expect(find.text('Записи'), findsOneWidget);
      expect(find.text('Ещё'), findsNothing);
      expect(find.text('Запись'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Ещё'));
      await tester.pumpAndSettle();

      expect(find.text('Ещё'), findsOneWidget);
      expect(find.text('Записи'), findsNothing);

      expect(find.text('Фарзод Сафаров'), findsOneWidget);
      expect(find.text('Студия Сабт · Душанбе'), findsNothing);
      expect(find.text('sabt.tj/sabt-real'), findsOneWidget);
      expect(find.text('Активно 3 из 3'), findsOneWidget);
      expect(find.text('6 рабочих дней в неделю'), findsOneWidget);

      // Open Services screen and add, edit, and delete a service
      await tester.ensureVisible(find.text('Услуги и цены'));
      await tester.tap(find.text('Услуги и цены'));
      await tester.pumpAndSettle();
      expect(find.text('Активно 3 из 3'), findsNothing);
      expect(find.text('Добавить услугу'), findsOneWidget);
      // Header '+' button is hidden while the top wide button is visible
      final headerAddOpacity = tester.widget<AnimatedOpacity>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(headerAddOpacity.opacity, 0.0);

      await tester.tap(find.text('Добавить услугу'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Название услуги'),
        'Детская стрижка',
      );
      await tester.tap(find.text('Добавить в каталог'));
      await tester.pumpAndSettle();
      expect(find.text('Детская стрижка'), findsOneWidget);

      // Edit newly added service by tapping on its card
      await tester.ensureVisible(find.text('Детская стрижка'));
      await tester.tap(find.text('Детская стрижка'));
      await tester.pumpAndSettle();
      expect(find.text('Редактировать услугу'), findsOneWidget);
      expect(find.text('Активна в каталоге'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, 'Название услуги'),
        'Стрижка детская VIP',
      );
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Стрижка детская VIP'), findsOneWidget);

      // Delete service with inline confirmation
      await tester.ensureVisible(find.text('Стрижка детская VIP'));
      await tester.tap(find.text('Стрижка детская VIP'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить услугу'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();
      expect(find.text('Стрижка детская VIP'), findsNothing);

      // Navigate back from Services screen
      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Активно 3 из 3'), findsOneWidget);

      // Open Work Schedule screen (app_business flow): choose Mon–Fri preset (with 12:00–13:00 break),
      // adjust break start by +30m, and save in one request
      await tester.ensureVisible(find.text('График работы'));
      await tester.tap(find.text('График работы'));
      await tester.pumpAndSettle();

      expect(find.text('Свой график'), findsOneWidget);
      await tester.tap(find.text('Пн–Пт'));
      await tester.pumpAndSettle();

      // Default break 12:00–13:00 is enabled with fine-tuning controls visible
      expect(find.text('Перерыв'), findsOneWidget);
      expect(find.text('12:00–13:00'), findsOneWidget);
      await tester.ensureVisible(find.text('Начало перерыва'));
      await tester.tap(find.bySemanticsLabel('Начало перерыва позже'));
      await tester.pumpAndSettle();
      expect(find.text('12:30–13:00'), findsOneWidget);

      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('5 рабочих дней в неделю'), findsOneWidget);

      // Creating a booking while on More tab switches automatically to Schedule tab
      await tester.tap(find.text('Запись'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Быстрая (без имени)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Создать запись'));
      await tester.pumpAndSettle();

      expect(find.text('Записи'), findsOneWidget);
      expect(find.text('Гость (быстрая запись)'), findsOneWidget);
    },
  );

  testWidgets(
    '14-day strip scrolls horizontally and animated calendar picks dates across months',
    (WidgetTester tester) async {
      await pumpAuthenticatedAtSize(tester, const Size(360, 780));

      // Scroll the 14-day strip horizontally to reach Dec 14
      final stripList = find.byType(ListView).at(1);
      await tester.drag(stripList, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('14'), findsOneWidget);

      await tester.tap(find.text('14'));
      await tester.pumpAndSettle();
      expect(find.text('Пн, 14 декабря'), findsOneWidget);

      // Tapping the already-selected day cell opens the animated calendar
      await tester.tap(find.text('14'));
      await tester.pumpAndSettle();
      expect(find.text('Выберите дату'), findsOneWidget);
      expect(find.text('Вчера'), findsOneWidget);
      expect(find.text('Сегодня'), findsOneWidget);
      expect(find.text('Завтра'), findsOneWidget);
      expect(find.text('Декабрь 2026'), findsOneWidget);

      // Move to January 2027, pick 15th, and confirm
      await tester.tap(find.bySemanticsLabel('Следующий месяц'));
      await tester.pumpAndSettle();
      expect(find.text('Январь 2027'), findsOneWidget);

      await tester.tap(find.text('15').last);
      await tester.pumpAndSettle();
      expect(find.text('Показать Пт, 15 января'), findsOneWidget);

      await tester.tap(find.text('Показать Пт, 15 января'));
      await tester.pumpAndSettle();
      expect(find.text('Выберите дату'), findsNothing);
      expect(find.text('Пт, 15 января'), findsOneWidget);

      // Tapping the header date also opens the calendar
      await tester.tap(find.text('Пт, 15 января'));
      await tester.pumpAndSettle();
      expect(find.text('Выберите дату'), findsOneWidget);
      expect(find.text('Январь 2027'), findsOneWidget);

      // Rapid double-tap on previous month mid-flight lands cleanly on November 2026
      await tester.tap(find.bySemanticsLabel('Предыдущий месяц'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.bySemanticsLabel('Предыдущий месяц'));
      await tester.pumpAndSettle();
      expect(find.text('Ноябрь 2026'), findsOneWidget);

      // Swiping PageView left moves to December 2026
      await tester.drag(find.byType(PageView), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.text('Декабрь 2026'), findsOneWidget);
    },
  );

  testWidgets(
    'Header notifications bell shows unread badge, opens feed, marks read, and jumps to appointment date',
    (WidgetTester tester) async {
      final backend = await pumpAuthenticatedAtSize(
        tester,
        const Size(390, 844),
      );

      // Bell button in header displays unread count for records only (2, excluding analytics summaries)
      expect(find.bySemanticsLabel('Уведомления'), findsOneWidget);
      expect(find.text('2'), findsWidgets);

      await tester.tap(find.bySemanticsLabel('Уведомления'));
      await tester.pumpAndSettle();

      expect(find.text('Уведомления'), findsOneWidget);
      expect(find.text('Аналитика'), findsNothing);
      expect(find.text('Система'), findsNothing);
      expect(find.text('Новая запись'), findsOneWidget);
      expect(find.text('Проверка присутствия'), findsOneWidget);
      expect(find.text('Итоги дня'), findsNothing);
      expect(find.text('Итоги ноября'), findsNothing);

      // Tapping a record notification marks it read and jumps schedule to 4 декабря
      await tester.tap(find.text('Новая запись'));
      await tester.pumpAndSettle();

      expect(backend.calls, contains('POST /dashboard/notifications/read'));
      expect(find.text('Пт, 4 декабря'), findsOneWidget);
      expect(find.text('Фируз Шарипов'), findsOneWidget);

      // Open notifications again and mark all remaining as read
      await tester.tap(find.bySemanticsLabel('Уведомления'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Прочитать все'));
      await tester.pumpAndSettle();

      expect(backend.calls, contains('POST /dashboard/notifications/all-read'));
    },
  );

  testWidgets(
    'Services screen shows header + button only after scrolling past the wide Add Service button',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final backend = FakeSabtBackend(
        services: [
          for (var i = 1; i <= 14; i++)
            {
              'id': 'svc-$i',
              'name': 'Услуга $i',
              'price': 50 + i * 10,
              'time': 30,
              'isActive': true,
              'employeeIds': ['emp-1'],
            },
        ],
      );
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

      await tester.pumpWidget(SabtApp(authController: auth, viewModel: vm));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Ещё'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Услуги и цены'));
      await tester.tap(find.text('Услуги и цены'));
      await tester.pumpAndSettle();

      Finder headerOpacityFinder() => find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AnimatedOpacity),
      );

      // Initially at top: wide button visible, header '+' hidden
      expect(tester.widget<AnimatedOpacity>(headerOpacityFinder()).opacity, 0);

      // Scroll down past the wide 'Добавить услугу' button
      final listFinder = find.byType(ListView).last;
      await tester.drag(listFinder, const Offset(0, -240));
      await tester.pumpAndSettle();

      expect(tester.widget<AnimatedOpacity>(headerOpacityFinder()).opacity, 1);

      // Tapping header '+' opens the New Service sheet
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.bySemanticsLabel('Добавить услугу'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Новая услуга'), findsOneWidget);
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();

      // Scroll back to top: header '+' hides again
      await tester.drag(listFinder, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedOpacity>(headerOpacityFinder()).opacity, 0);
    },
  );

  testWidgets(
    'Revenue card toggles smoothly between 7 дней and Месяц with monthly chart',
    (WidgetTester tester) async {
      final backend = await pumpAuthenticatedAtSize(
        tester,
        const Size(390, 844),
      );

      await tester.tap(find.bySemanticsLabel('Ещё'));
      await tester.pumpAndSettle();

      // Default is 7 дней (week)
      expect(find.text('ИТОГИ ЗА НЕДЕЛЮ'), findsOneWidget);
      expect(find.text('7 дней'), findsOneWidget);
      expect(find.text('1\u00A0060 TJS'), findsOneWidget);

      // Tap '7 дней' to switch smoothly to 'Месяц'
      await tester.tap(find.text('7 дней'));
      await tester.pumpAndSettle();

      expect(find.text('ИТОГИ ЗА МЕСЯЦ'), findsOneWidget);
      expect(find.text('Месяц'), findsOneWidget);
      expect(find.text('2\u00A0480 TJS'), findsOneWidget);
      expect(backend.analyticsPeriodsRequested, contains('month'));

      // Select day 2 in the monthly chart
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('410 TJS', findRichText: true),
        findsOneWidget,
      );

      // Rapid toggle back and forth during AnimatedSwitcher transition must not throw
      await tester.tap(find.text('Месяц'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text('7 дней'));
      await tester.pumpAndSettle();
      expect(find.text('Месяц'), findsOneWidget);
      expect(find.text('2\u00A0480 TJS'), findsOneWidget);

      // Final toggle back to 7 дней
      await tester.tap(find.text('Месяц'));
      await tester.pumpAndSettle();
      expect(find.text('ИТОГИ ЗА НЕДЕЛЮ'), findsOneWidget);
      expect(find.text('7 дней'), findsOneWidget);
      expect(find.text('1\u00A0060 TJS'), findsOneWidget);
    },
  );
}
