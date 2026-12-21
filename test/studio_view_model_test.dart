import 'package:flutter_test/flutter_test.dart';
import 'package:sabt/data/repositories/studio_api_repository.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/domain/models/week_schedule.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';

import 'support/fake_sabt_backend.dart';

void main() {
  group('StudioViewModel (live Sabt API)', () {
    const adminUser = UserProfile(
      id: 'emp-1',
      name: 'Фарзод Сафаров',
      phone: '+992935124018',
      company: UserCompany(
        id: 'comp-1',
        name: 'Студия Сабт',
        slug: 'sabt-real',
        address: 'Душанбе',
      ),
      role: UserRole(id: 1, name: 'superAdmin'),
      isSuperAdmin: true,
    );

    Future<(StudioViewModel, FakeSabtBackend)> createBoundVm() async {
      final backend = FakeSabtBackend();
      final vm = StudioViewModel(
        repository: StudioApiRepository(dio: backend.createDio()),
        clockNow: DateTime(2026, 12, 3),
      );
      vm.bindUser(adminUser);
      await vm.refreshAll();
      return (vm, backend);
    }

    test('repeated bind and unchanged responses do not notify', () async {
      final (vm, _) = await createBoundVm();
      addTearDown(vm.dispose);
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.bindUser(adminUser);
      await vm.loadStripCounts();
      await vm.loadUnreadNotificationsCount();

      expect(notifications, 0);
    });

    test('scheduleViewState changes only with schedule data', () async {
      final (vm, _) = await createBoundVm();
      addTearDown(vm.dispose);
      final initial = vm.scheduleViewState;

      await vm.loadServices();
      await vm.setAnalyticsPeriod(AnalyticsPeriod.month);
      vm.selectChartIndex(0);
      expect(vm.scheduleViewState, initial);

      vm.selectFilter(ScheduleFilter.all);
      final filtered = vm.scheduleViewState;
      expect(filtered, isNot(initial));

      await vm.updateAppointmentStatus('appt-3', AppointmentStatus.cancelled);
      expect(vm.scheduleViewState, isNot(filtered));
    });

    test('loads real DB state with zero mock fallbacks', () async {
      final (vm, backend) = await createBoundVm();
      addTearDown(vm.dispose);

      expect(vm.profile.name, 'Студия Сабт');
      expect(vm.profile.bookingPath, 'sabt.tj/sabt-real');
      expect(vm.selectedDay.label, 'Чт, 3 декабря');
      expect(vm.selectedDayAppointments.length, 3);
      expect(vm.activeTodayCount, 3);
      expect(vm.weekRevenueTotal, 1060);
      expect(vm.activeServicesCount, 3);
      expect(vm.openDaysCount, 6);
      expect(vm.activeWorkPreset, WorkSchedulePreset.sixOne);
      expect(
        backend.calls,
        containsAll([
          'GET /mobile/appointments',
          'GET /mobile/appointments/counts',
          'GET /mobile/v2/analytics',
          'GET /mobile/services',
          'GET /mobile/employees/emp-1',
        ]),
      );
    });

    test(
      'creating quick booking persists via POST and updates slots',
      () async {
        final (vm, backend) = await createBoundVm();
        addTearDown(vm.dispose);

        final freeBefore = vm.selectedDayFreeSlots;
        expect(freeBefore, contains('09:00'));

        await vm.createAppointment(
          mode: BookingMode.quick,
          serviceId: 'svc-1',
          durationMinutes: 45,
          time: '09:00',
        );

        expect(backend.calls, contains('POST /mobile/appointments'));
        expect(vm.activeTodayCount, 4);
        expect(vm.selectedDayFreeSlots, isNot(contains('09:00')));
      },
    );

    test('cancelling and deleting appointments call PATCH/DELETE and update day list', () async {
      final (vm, backend) = await createBoundVm();
      addTearDown(vm.dispose);

      await vm.updateAppointmentStatus('appt-3', AppointmentStatus.cancelled);
      expect(
        backend.calls,
        contains('PATCH /mobile/appointments/appt-3/change-status'),
      );
      expect(vm.activeTodayCount, 2);
      expect(vm.selectedDayFreeSlots, contains('15:00'));

      await vm.deleteAppointment('appt-1');
      expect(backend.calls, contains('DELETE /mobile/appointments/appt-1'));
      expect(vm.findAppointmentById('appt-1'), isNull);
      expect(vm.selectedDayAppointments.length, 2);
    });

    test(
      'services and work schedule mutations persist to DB endpoints',
      () async {
        final (vm, backend) = await createBoundVm();
        addTearDown(vm.dispose);

        await vm.toggleServiceActive('svc-1');
        expect(backend.calls, contains('POST /mobile/services/svc-1'));
        expect(vm.activeServicesCount, 2);

        await vm.addService(
          name: 'Окрашивание',
          priceTjs: 150,
          durationMinutes: 50,
        );
        expect(backend.calls, contains('POST /mobile/services'));
        expect(vm.services.length, 4);
        expect(vm.activeServicesCount, 3);

        final created = vm.services.last;
        await vm.updateService(
          service: created,
          name: 'Окрашивание премиум',
          priceTjs: 200,
          durationMinutes: 60,
          isActive: true,
          description: 'С уходом',
        );
        expect(backend.calls, contains('POST /mobile/services/${created.id}'));
        expect(vm.services.last.name, 'Окрашивание премиум');
        expect(vm.services.last.priceTjs, 200);
        expect(vm.services.last.durationMinutes, 60);

        await vm.deleteService(created.id);
        expect(
          backend.calls,
          contains('DELETE /mobile/services/${created.id}'),
        );
        expect(vm.services.length, 3);

        await vm.applyWorkPreset(WorkSchedulePreset.fiveTwo);
        expect(backend.calls, contains('POST /mobile/employees/emp-1'));
        expect(vm.openDaysCount, 5);
        expect(vm.activeWorkPreset, WorkSchedulePreset.fiveTwo);

        await vm.updateWorkDay(
          index: 0,
          isOpen: true,
          intervals: const [
            TimeRangeMinutes(10 * 60, 14 * 60),
            TimeRangeMinutes(15 * 60, 20 * 60),
          ],
          applyToAllOpenDays: true,
        );
        expect(vm.workSchedule[0].hoursLabel, '10:00 – 14:00, 15:00 – 20:00');
        expect(vm.workSchedule[4].hoursLabel, '10:00 – 14:00, 15:00 – 20:00');
        expect(backend.schedule['monday'], ['10:00-14:00', '15:00-20:00']);

        await vm.setOnlineBookingEnabled(false);
        expect(vm.onlineBookingEnabled, isFalse);
      },
    );

    test(
      'day strip exposes 14 days, shifts on distant date, and clears on logout',
      () async {
        final (vm, _) = await createBoundVm();
        addTearDown(vm.dispose);

        expect(vm.days.length, 14);
        expect(vm.days.first.key, '2026-12-01');
        expect(vm.days.last.key, '2026-12-14');

        vm.selectDate(DateTime(2026, 12, 12));
        expect(vm.selectedDay.label, 'Сб, 12 декабря');
        expect(vm.days.first.key, '2026-12-01');

        vm.selectDate(DateTime(2027, 1, 15));
        expect(vm.selectedDay.label, 'Пт, 15 января');
        expect(vm.days.length, 14);
        expect(vm.days.any((d) => d.key == '2027-01-15'), isTrue);

        // Logout clears all cached DB state
        vm.bindUser(null);
        expect(vm.profile.name, isEmpty);
        expect(vm.selectedDayAppointments, isEmpty);
        expect(vm.services, isEmpty);
        expect(vm.workSchedule, isEmpty);
        expect(vm.weekRevenueTotal, 0);
      },
    );

    test('DaySchedule and WeekScheduleEditorState map work hours and breaks identically to app_business', () {
      // Parses 2 API slots into workStart..workEnd + breakStart..breakEnd
      final parsed = DaySchedule.fromIntervals(const [
        TimeRangeMinutes(9 * 60, 12 * 60),
        TimeRangeMinutes(13 * 60, 19 * 60),
      ])!;
      expect(parsed.hours, '09:00–19:00');
      expect(parsed.hasBreak, isTrue);
      expect(parsed.breakLabel, '12:00–13:00');
      expect(parsed.toIntervals().map((r) => r.formatted).toList(), [
        '09:00-12:00',
        '13:00-19:00',
      ]);

      // Shifting break keeps it strictly inside work hours
      final shiftedBreak = parsed.shiftBreakStart(30).shiftBreakEnd(30);
      expect(shiftedBreak.breakLabel, '12:30–13:30');
      expect(shiftedBreak.toIntervals().map((r) => r.formatted).toList(), [
        '09:00-12:30',
        '13:30-19:00',
      ]);

      // Short shift cannot fit a break
      const tiny = DaySchedule(workStart: '08:00', workEnd: '08:30');
      expect(tiny.toggleBreak(), isNull);

      // Preset Mon–Fri enables 5 days 09:00–18:00 with default 12:00–13:00 break
      final state = WeekScheduleEditorState.fromWorkDays(
        WorkDay.listFromScheduleJson(const <String, dynamic>{}),
      ).choosePreset(SchedulePreset.monFri);
      expect(state.selectedDays, {0, 1, 2, 3, 4});
      final workDays = state.toWorkDays();
      expect(WorkDay.toScheduleMap(workDays)['monday'], [
        '09:00-12:00',
        '13:00-18:00',
      ]);
      expect(WorkDay.toScheduleMap(workDays).containsKey('saturday'), isFalse);
    });

    test(
      'toggling analytics period switches between week and month via API',
      () async {
        final (vm, backend) = await createBoundVm();
        addTearDown(vm.dispose);

        expect(vm.analyticsPeriod, AnalyticsPeriod.week);
        expect(vm.weekRevenueTotal, 1060);
        expect(vm.weeklyRevenue.length, 7);
        expect(backend.analyticsPeriodsRequested, isNotEmpty);
        expect(backend.analyticsPeriodsRequested, everyElement('week'));

        backend.analyticsPeriodsRequested.clear();
        await vm.toggleAnalyticsPeriod();
        expect(vm.analyticsPeriod, AnalyticsPeriod.month);
        expect(vm.weekRevenueTotal, 2480);
        expect(vm.weeklyRevenue.length, 12);
        expect(vm.weeklyRevenue.first.shortDay, '1');
        expect(vm.weeklyRevenue[vm.selectedChartIndex].dateKey, '2026-12-03');
        expect(backend.analyticsPeriodsRequested, ['month']);

        await vm.toggleAnalyticsPeriod();
        expect(vm.analyticsPeriod, AnalyticsPeriod.week);
        expect(vm.weekRevenueTotal, 1060);
        expect(vm.weeklyRevenue.length, 7);
      },
    );

    test(
      'switching days never shows the previous day and reuses cached days',
      () async {
        final (vm, _) = await createBoundVm();
        addTearDown(vm.dispose);
        await pumpEventQueue();

        // Непосещённый день: пока идёт запрос, записей прошлого дня не видно.
        vm.selectDate(DateTime(2026, 12, 7));
        expect(vm.isSelectedDayLoaded, isFalse);
        expect(vm.isLoadingDay, isTrue);
        expect(vm.selectedDayAppointments, isEmpty);
        expect(vm.selectedDayFreeSlots, isEmpty);
        await pumpEventQueue();
        expect(vm.isSelectedDayLoaded, isTrue);
        expect(vm.isLoadingDay, isFalse);

        // Уже загруженный день показывается сразу, без индикатора загрузки.
        vm.selectDate(DateTime(2026, 12, 3));
        expect(vm.isSelectedDayLoaded, isTrue);
        expect(vm.isLoadingDay, isFalse);
        expect(vm.selectedDayAppointments.length, 3);

        // Соседний день подгружен заранее.
        vm.selectDate(DateTime(2026, 12, 4));
        expect(vm.isSelectedDayLoaded, isTrue);
        await pumpEventQueue();
      },
    );

    test('notifications expose only records and client events, excluding summaries and analytics', () async {
      final (vm, _) = await createBoundVm();
      addTearDown(vm.dispose);

      // 2 unread record notifications + 2 unread analytics summaries in fake DB -> badge shows 2
      expect(vm.unreadNotificationsCount, 2);

      final page = await vm.fetchNotifications();
      expect(page.items.length, 2);
      expect(
        page.items.map((n) => n.title),
        containsAll(['Новая запись', 'Проверка присутствия']),
      );
      expect(page.items.every((n) => n.isRecordNotification), isTrue);

      // Первая страница подгружена заранее для мгновенного открытия экрана.
      expect(vm.cachedNotificationsFirstPage?.items.length, 2);

      await vm.markNotificationRead(page.items.first);
      expect(vm.unreadNotificationsCount, 1);
      expect(
        vm.cachedNotificationsFirstPage!.items
            .firstWhere((n) => n.id == page.items.first.id)
            .isRead,
        isTrue,
      );

      await vm.markAllNotificationsRead();
      expect(vm.unreadNotificationsCount, 0);
    });
  });
}
