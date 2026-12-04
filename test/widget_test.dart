import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/app/sabt_lite_app.dart';
import 'package:sabt_lite/core/network/sabt_api_client.dart';
import 'package:sabt_lite/core/storage/token_storage.dart';
import 'package:sabt_lite/data/repositories/auth_repository.dart';
import 'package:sabt_lite/data/repositories/profile_repository.dart';
import 'package:sabt_lite/data/repositories/studio_api_repository.dart';
import 'package:sabt_lite/domain/models/user_profile.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';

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

    await tester.pumpWidget(SabtLiteApp(authController: auth, viewModel: vm));
    await tester.pumpAndSettle();
    return backend;
  }

  testWidgets(
    'Schedule screen renders live DB day header, appointments, and switches days/filters',
    (WidgetTester tester) async {
      await pumpAuthenticatedAtSize(tester, const Size(390, 844));

      expect(find.text('Чт, 3 декабря'), findsOneWidget);
      expect(find.text('Студия Сабт'), findsOneWidget);
      expect(find.text('Алишер Рахимов'), findsOneWidget);

      // Switch to Friday (4 декабря)
      await tester.tap(find.text('Пт'));
      await tester.pumpAndSettle();
      expect(find.text('Пт, 4 декабря'), findsOneWidget);
      expect(find.text('Фируз Шарипов'), findsOneWidget);

      // Switch to Free Slots filter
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

    // Open appointment detail and change status
    await tester.tap(find.text('Сиёвуш Каримов'));
    await tester.pumpAndSettle();
    expect(find.text('Детали записи'), findsOneWidget);

    await tester.tap(find.text('Выполнен').last);
    await tester.pumpAndSettle();
    expect(find.text('Детали записи'), findsNothing);
    expect(
      backend.calls,
      contains('PATCH /mobile/appointments/appt-2/change-status'),
    );

    // Open New Booking sheet, pick service from selector sheet, and create quick booking
    await tester.tap(find.text('Запись'));
    await tester.pumpAndSettle();
    expect(find.text('Новая запись'), findsOneWidget);

    await tester.tap(find.text('Мужская стрижка').last);
    await tester.pumpAndSettle();
    expect(find.text('Выберите услугу'), findsOneWidget);
    await tester.tap(find.text('Стрижка + борода').last);
    await tester.pumpAndSettle();
    expect(find.text('Выберите услугу'), findsNothing);
    expect(find.text('120 TJS · 60 мин'), findsOneWidget);

    await tester.tap(find.text('Быстрая (без имени)'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Быстрая запись сразу займёт слот'),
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
      expect(find.text('Добавить услугу'), findsOneWidget);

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
    },
  );

  testWidgets(
    'Header notifications bell shows unread badge, opens feed, marks read, and jumps to appointment date',
    (WidgetTester tester) async {
      final backend = await pumpAuthenticatedAtSize(
        tester,
        const Size(390, 844),
      );

      // Bell button in header displays unread count from DB (2)
      expect(find.bySemanticsLabel('Уведомления'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Уведомления'));
      await tester.pumpAndSettle();

      expect(find.text('Уведомления'), findsOneWidget);
      expect(find.text('Новая запись'), findsOneWidget);
      expect(find.text('Итоги дня'), findsOneWidget);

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
}
