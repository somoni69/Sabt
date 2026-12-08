import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/data/repositories/studio_api_repository.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/domain/models/notification_item.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/domain/models/user_profile.dart';

/// ViewModel для Sabt — работает исключительно с реальной БД Sabt API.
class StudioViewModel extends ChangeNotifier {
  StudioViewModel({required this._repository, DateTime? clockNow})
    : _todayDate = RuDates.dateOnly(clockNow ?? DateTime.now()),
      _selectedDate = RuDates.dateOnly(clockNow ?? DateTime.now()),
      _stripStartDate = RuDates.dateOnly(clockNow ?? DateTime.now())
          .subtract(const Duration(days: 2));

  static const int stripDayCount = 14;

  final StudioApiRepository _repository;
  final DateTime _todayDate;

  bool _disposed = false;
  String? _currentUserId;
  bool _canManageCompany = false;
  StudioProfile _profile = StudioProfile.empty;

  DateTime _selectedDate;
  DateTime _stripStartDate;
  ScheduleFilter _statusFilter = ScheduleFilter.free;

  // --- Расписание ---
  List<MasterTimetable> _masters = const [];
  String? _selectedMasterId;
  bool _isLoadingDay = false;
  String? _dayError;
  int _dayRequestToken = 0;

  // --- Счётчики записей по датам (точки и бейдж) ---
  final Map<String, int> _dayCounts = <String, int>{};

  // --- Аналитика (7 дней / месяц) ---
  AnalyticsPeriod _analyticsPeriod = AnalyticsPeriod.week;
  final Map<AnalyticsPeriod, WeeklyAnalyticsSummary> _analyticsCache = {};
  int _analyticsRequestToken = 0;
  List<DailyRevenuePoint> _weeklyRevenue = const [];
  int _weekRevenueTotal = 0;
  int _selectedChartIndex = 0;
  bool _isLoadingAnalytics = false;
  String? _analyticsError;

  // --- Услуги ---
  List<ServiceItem> _services = const [];
  bool _isLoadingServices = false;
  String? _servicesError;

  // --- График работы и онлайн-запись ---
  EmployeeDetails? _employeeDetails;
  List<WorkDay> _workSchedule = const [];
  bool _onlineBookingEnabled = false;
  bool _isLoadingSchedule = false;
  bool _isSavingSchedule = false;
  String? _scheduleError;

  // --- Уведомления ---
  Map<String, int> _unreadNotificationCounts = const {};

  // Getters
  StudioProfile get profile => _profile;
  bool get canManageCompany => _canManageCompany;
  DateTime get todayDate => _todayDate;
  DateTime get selectedDate => _selectedDate;
  String get selectedDayKey => RuDates.key(_selectedDate);
  ScheduleFilter get statusFilter => _statusFilter;
  int get unreadNotificationsCount =>
      _unreadNotificationCounts[NotificationItem.recordsCategory] ?? 0;
  Map<String, int> get unreadNotificationsByCategory =>
      UnmodifiableMapView(_unreadNotificationCounts);

  bool get isLoadingDay => _isLoadingDay;
  String? get dayError => _dayError;
  UnmodifiableListView<MasterTimetable> get masters =>
      UnmodifiableListView(_masters);
  String? get selectedMasterId => _selectedMasterId;

  MasterTimetable? get selectedMaster {
    if (_masters.isEmpty) return null;
    if (_selectedMasterId != null) {
      for (final m in _masters) {
        if (m.id == _selectedMasterId) return m;
      }
    }
    if (_currentUserId != null) {
      for (final m in _masters) {
        if (m.id == _currentUserId) return m;
      }
    }
    return _masters.first;
  }

  /// ID сотрудника, на которого создаётся новая запись.
  String? get bookingEmployeeId => selectedMaster?.id ?? _currentUserId;

  List<ScheduleDay> get days => List<ScheduleDay>.generate(stripDayCount, (i) {
    final d = _stripStartDate.add(Duration(days: i));
    return ScheduleDay.fromDate(d, isToday: RuDates.isSameDay(d, _todayDate));
  }, growable: false);

  ScheduleDay get selectedDay => ScheduleDay.fromDate(
    _selectedDate,
    isToday: RuDates.isSameDay(_selectedDate, _todayDate),
  );

  List<Appointment> get selectedDayAppointments =>
      selectedMaster?.appointments ?? const [];

  List<Appointment> get filteredAppointments {
    final dayItems = selectedDayAppointments;
    return switch (_statusFilter) {
      ScheduleFilter.free => const [],
      ScheduleFilter.all => dayItems,
    };
  }

  List<WorkDay> get _effectiveSchedule =>
      selectedMaster?.workDays.isNotEmpty == true
      ? selectedMaster!.workDays
      : _workSchedule;

  bool isWorkDayOff(DateTime date) {
    final schedule = _effectiveSchedule;
    if (schedule.isEmpty) return false;
    final idx = date.weekday - 1;
    if (idx < 0 || idx >= schedule.length) return false;
    return !schedule[idx].isOpen;
  }

  /// Свободные окна активного мастера на выбранный день из его реального графика и записей.
  List<String> get selectedDayFreeSlots {
    final schedule = _effectiveSchedule;
    if (schedule.isEmpty) return const [];
    final idx = _selectedDate.weekday - 1;
    if (idx < 0 || idx >= schedule.length) return const [];
    final workDay = schedule[idx];
    if (!workDay.isOpen || workDay.intervals.isEmpty) return const [];

    final busy = selectedDayAppointments
        .where((a) => a.occupiesSlot)
        .map((a) => TimeRangeMinutes(a.startMinutes, a.endMinutes))
        .toList();

    final slots = <String>[];
    for (final interval in workDay.intervals) {
      var cursor = interval.start;
      while (cursor + 30 <= interval.end) {
        final slotEnd = math.min(cursor + 60, interval.end);
        final overlaps = busy.any((b) => cursor < b.end && slotEnd > b.start);
        if (!overlaps) {
          slots.add(
            '${(cursor ~/ 60).toString().padLeft(2, '0')}:'
            '${(cursor % 60).toString().padLeft(2, '0')}',
          );
          cursor += 60;
        } else {
          cursor += 30;
        }
      }
    }
    return slots;
  }

  bool hasAppointmentsOnDay(String dayKey) => (_dayCounts[dayKey] ?? 0) > 0;

  int appointmentsCountOnDate(DateTime date) {
    final key = RuDates.key(date);
    if (key == selectedDayKey && !_isLoadingDay && _dayError == null) {
      return selectedDayAppointments
          .where((a) => a.status != AppointmentStatus.cancelled)
          .length;
    }
    return _dayCounts[key] ?? 0;
  }

  int freeSlotsCountOnDate(DateTime date) {
    final key = RuDates.key(date);
    if (key == selectedDayKey) return selectedDayFreeSlots.length;
    if (isWorkDayOff(date)) return 0;
    final idx = date.weekday - 1;
    final schedule = _effectiveSchedule;
    if (schedule.isEmpty || idx < 0 || idx >= schedule.length) return 0;
    final totalHours = schedule[idx].intervals.fold<int>(
      0,
      (sum, r) => sum + ((r.end - r.start) ~/ 60),
    );
    return math.max(0, totalHours - appointmentsCountOnDate(date));
  }

  int countForFilter(ScheduleFilter filter) {
    final dayItems = selectedDayAppointments;
    return switch (filter) {
      ScheduleFilter.free => selectedDayFreeSlots.length,
      ScheduleFilter.all => dayItems.length,
    };
  }

  int get activeTodayCount {
    final todayKey = RuDates.key(_todayDate);
    if (selectedDayKey == todayKey && !_isLoadingDay && _dayError == null) {
      return selectedDayAppointments.where((a) => a.countsAsActive).length;
    }
    return _dayCounts[todayKey] ?? 0;
  }

  // Аналитика
  AnalyticsPeriod get analyticsPeriod => _analyticsPeriod;
  bool get isLoadingAnalytics => _isLoadingAnalytics;
  String? get analyticsError => _analyticsError;
  List<DailyRevenuePoint> get weeklyRevenue => _weeklyRevenue;
  int get weekRevenueTotal => _weekRevenueTotal;
  int get selectedChartIndex => _selectedChartIndex;
  int get maxDailyRevenue =>
      _weeklyRevenue.fold<int>(1, (maxVal, p) => math.max(maxVal, p.revenue));

  // Услуги
  UnmodifiableListView<ServiceItem> get services =>
      UnmodifiableListView(_services);
  bool get isLoadingServices => _isLoadingServices;
  String? get servicesError => _servicesError;
  List<ServiceItem> get activeServices =>
      _services.where((s) => s.active).toList(growable: false);
  int get activeServicesCount => _services.where((s) => s.active).length;

  // График и онлайн-запись
  UnmodifiableListView<WorkDay> get workSchedule =>
      UnmodifiableListView(_workSchedule);
  bool get onlineBookingEnabled => _onlineBookingEnabled;
  bool get isLoadingSchedule => _isLoadingSchedule;
  bool get isSavingSchedule => _isSavingSchedule;
  String? get scheduleError => _scheduleError;
  bool get canEditSchedule => _canManageCompany && _employeeDetails != null;
  int get openDaysCount => _workSchedule.where((w) => w.isOpen).length;

  WorkSchedulePreset? get activeWorkPreset {
    if (_workSchedule.length != 7) return null;
    final flags = _workSchedule.map((w) => w.isOpen).toList();
    if (flags.sublist(0, 5).every((v) => v) && !flags[5] && !flags[6]) {
      return WorkSchedulePreset.fiveTwo;
    }
    if (flags.sublist(0, 6).every((v) => v) && !flags[6]) {
      return WorkSchedulePreset.sixOne;
    }
    if (flags.every((v) => v)) return WorkSchedulePreset.everyDay;
    return null;
  }

  Appointment? findAppointmentById(String id) {
    for (final item in selectedDayAppointments) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Все свободные окна выбранного дня в строгом хронологическом порядке.
  List<String> get bookingFreeSlots => selectedDayFreeSlots;

  /// Полная сетка слотов рабочего дня с шагом 30 минут и признаком занятости.
  /// Если день выходной или график не задан — предлагает стандартную сетку 09:00–20:30.
  List<BookingTimeSlot> bookingTimeGridForDuration(int durationMinutes) {
    final safeDuration = math.max(5, durationMinutes);
    final schedule = _effectiveSchedule;
    final idx = _selectedDate.weekday - 1;
    final hasWorkIntervals =
        schedule.isNotEmpty &&
        idx >= 0 &&
        idx < schedule.length &&
        schedule[idx].isOpen &&
        schedule[idx].intervals.isNotEmpty;

    final intervals = hasWorkIntervals
        ? schedule[idx].intervals
        : const [TimeRangeMinutes(9 * 60, 21 * 60)];

    final slots = <BookingTimeSlot>[];
    for (final interval in intervals) {
      var cursor = interval.start;
      while (cursor + 30 <= interval.end) {
        slots.add(
          BookingTimeSlot(
            time: TimeRangeMinutes.formatMinutes(cursor),
            isBusy: hasAppointmentConflict(cursor, safeDuration),
          ),
        );
        cursor += 30;
      }
    }
    return slots;
  }

  /// Свободные слоты с шагом 30 минут для выбора времени в форме записи.
  List<String> bookingSlotsForDuration(int durationMinutes) => [
    for (final slot in bookingTimeGridForDuration(durationMinutes))
      if (!slot.isBusy) slot.time,
  ];

  /// Проверяет, пересекается ли указанный интервал с существующей активной записью дня.
  bool hasAppointmentConflict(int startMinutes, int durationMinutes) {
    final endMinutes = startMinutes + math.max(5, durationMinutes);
    return selectedDayAppointments.any(
      (a) =>
          a.occupiesSlot &&
          startMinutes < a.endMinutes &&
          endMinutes > a.startMinutes,
    );
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Привязывает ViewModel к текущему авторизованному пользователю или полностью очищает при выходе.
  void bindUser(UserProfile? user) {
    if (user == null) {
      _clearAll();
      return;
    }

    final userChanged = _currentUserId != user.id;
    _currentUserId = user.id;
    _canManageCompany = user.role.hasAdminAccess;

    final slug = user.company.slug.trim();
    _profile = StudioProfile(
      name: user.company.name.trim(),
      city: user.company.address.trim(),
      bookingPath: slug.isNotEmpty ? 'sabt.tj/$slug' : '',
      bookingUrl: slug.isNotEmpty ? 'https://sabt.tj/$slug' : '',
    );
    _safeNotify();

    if (userChanged) {
      unawaited(refreshAll());
    }
  }

  void _clearAll() {
    _currentUserId = null;
    _canManageCompany = false;
    _profile = StudioProfile.empty;
    _statusFilter = ScheduleFilter.free;
    _masters = const [];
    _selectedMasterId = null;
    _isLoadingDay = false;
    _dayError = null;
    _dayCounts.clear();
    _analyticsPeriod = AnalyticsPeriod.week;
    _analyticsCache.clear();
    _analyticsRequestToken++;
    _weeklyRevenue = const [];
    _weekRevenueTotal = 0;
    _selectedChartIndex = 0;
    _isLoadingAnalytics = false;
    _analyticsError = null;
    _services = const [];
    _isLoadingServices = false;
    _servicesError = null;
    _employeeDetails = null;
    _workSchedule = const [];
    _onlineBookingEnabled = false;
    _isLoadingSchedule = false;
    _isSavingSchedule = false;
    _scheduleError = null;
    _unreadNotificationCounts = const {};
    _safeNotify();
  }

  Future<void> refreshAll() async {
    if (_currentUserId == null) return;
    await Future.wait([
      loadSelectedDay().then((_) => loadStripCounts()),
      loadWeeklyAnalytics(),
      loadServices(),
      loadWorkSchedule(),
      loadUnreadNotificationsCount(),
    ]);
  }

  Future<void> loadSelectedDay() async {
    if (_currentUserId == null) return;
    final token = ++_dayRequestToken;
    _isLoadingDay = true;
    _dayError = null;
    _safeNotify();

    try {
      final list = await _repository.fetchDayTimetable(_selectedDate);
      if (token != _dayRequestToken || _disposed) return;
      _masters = list;
      if (_selectedMasterId == null ||
          !_masters.any((m) => m.id == _selectedMasterId)) {
        _selectedMasterId = _masters.any((m) => m.id == _currentUserId)
            ? _currentUserId
            : (_masters.isNotEmpty ? _masters.first.id : null);
      }
      _dayCounts[selectedDayKey] = selectedDayAppointments
          .where((a) => a.status != AppointmentStatus.cancelled)
          .length;
    } on ApiError catch (err) {
      if (token != _dayRequestToken || _disposed) return;
      _dayError = err.message;
    } finally {
      if (token == _dayRequestToken && !_disposed) {
        _isLoadingDay = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadStripCounts() async {
    if (_currentUserId == null) return;
    final from = _stripStartDate;
    final to = _stripStartDate.add(const Duration(days: stripDayCount - 1));
    await loadCountsForRange(from: from, to: to);
  }

  Future<void> loadCountsForRange({
    required DateTime from,
    required DateTime to,
  }) async {
    if (_currentUserId == null) return;
    try {
      final counts = await _repository.fetchAppointmentCounts(
        from: from,
        to: to,
        employeeId: _selectedMasterId,
      );
      if (_disposed) return;
      // Обнуляем диапазон, чтобы удалённые записи не оставляли старые точки.
      var cursor = RuDates.dateOnly(from);
      final end = RuDates.dateOnly(to);
      while (!cursor.isAfter(end)) {
        final key = RuDates.key(cursor);
        _dayCounts[key] = counts[key] ?? 0;
        cursor = cursor.add(const Duration(days: 1));
      }
      _safeNotify();
    } catch (_) {
      // Точки календаря не блокируют основной UI при временной ошибке сети.
    }
  }

  Future<void> toggleAnalyticsPeriod() =>
      setAnalyticsPeriod(_analyticsPeriod.toggled);

  Future<void> setAnalyticsPeriod(AnalyticsPeriod period) async {
    if (_analyticsPeriod == period) return;
    _analyticsPeriod = period;
    _analyticsError = null;
    final cached = _analyticsCache[period];
    if (cached != null) {
      _applyAnalyticsSummary(cached);
      _safeNotify();
      unawaited(loadAnalytics(period: period, silent: true));
      return;
    }
    _safeNotify();
    await loadAnalytics(period: period);
  }

  void _applyAnalyticsSummary(WeeklyAnalyticsSummary summary) {
    _weeklyRevenue = summary.points;
    _weekRevenueTotal = summary.totalRevenue;
    final todayKey = RuDates.key(_todayDate);
    final todayIdx = _weeklyRevenue.indexWhere((p) => p.dateKey == todayKey);
    if (todayIdx >= 0) {
      _selectedChartIndex = todayIdx;
    } else if (_weeklyRevenue.isNotEmpty) {
      _selectedChartIndex = _weeklyRevenue.length - 1;
    } else {
      _selectedChartIndex = 0;
    }
  }

  Future<void> loadAnalytics({
    AnalyticsPeriod? period,
    bool silent = false,
  }) async {
    if (_currentUserId == null) return;
    final targetPeriod = period ?? _analyticsPeriod;
    final token = ++_analyticsRequestToken;
    if (!silent) {
      _isLoadingAnalytics = true;
      _analyticsError = null;
      _safeNotify();
    }

    try {
      final summary = await _repository.fetchAnalytics(
        date: _todayDate,
        period: targetPeriod,
      );
      if (_disposed || token != _analyticsRequestToken) return;
      _analyticsCache[targetPeriod] = summary;
      if (_analyticsPeriod == targetPeriod) {
        _applyAnalyticsSummary(summary);
      }
    } on ApiError catch (err) {
      if (_disposed || token != _analyticsRequestToken) return;
      if (_analyticsPeriod == targetPeriod) {
        _analyticsError = err.message;
        if (!_analyticsCache.containsKey(targetPeriod)) {
          _weeklyRevenue = const [];
          _weekRevenueTotal = 0;
          _selectedChartIndex = 0;
        }
      }
    } finally {
      if (!_disposed && token == _analyticsRequestToken) {
        _isLoadingAnalytics = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadWeeklyAnalytics() => loadAnalytics();

  Future<void> loadServices() async {
    if (_currentUserId == null) return;
    _isLoadingServices = true;
    _servicesError = null;
    _safeNotify();

    try {
      _services = await _repository.fetchServices(
        canManageServices: _canManageCompany,
      );
    } on ApiError catch (err) {
      if (_disposed) return;
      _servicesError = err.message;
    } finally {
      if (!_disposed) {
        _isLoadingServices = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadWorkSchedule() async {
    final userId = _currentUserId;
    if (userId == null) return;
    _isLoadingSchedule = true;
    _scheduleError = null;
    _safeNotify();

    try {
      if (_canManageCompany) {
        final details = await _repository.fetchEmployeeDetails(userId);
        if (_disposed) return;
        _employeeDetails = details;
        _workSchedule = details.workDays;
        _onlineBookingEnabled = details.onlineBooking;
      } else {
        final days = await _repository.fetchMySchedule();
        if (_disposed) return;
        _employeeDetails = null;
        _workSchedule = days;
        _onlineBookingEnabled = true;
      }
    } on ApiError catch (err) {
      if (_disposed) return;
      _scheduleError = err.message;
    } finally {
      if (!_disposed) {
        _isLoadingSchedule = false;
        _safeNotify();
      }
    }
  }

  void selectMaster(String employeeId) {
    if (_selectedMasterId == employeeId) return;
    _selectedMasterId = employeeId;
    _safeNotify();
    unawaited(loadStripCounts());
  }

  void selectDay(String dayKey) => selectDate(RuDates.parseKey(dayKey));

  void selectDate(DateTime date) {
    final normalized = RuDates.dateOnly(date);
    final stripEnd = _stripStartDate.add(
      const Duration(days: stripDayCount - 1),
    );
    final outOfRange =
        normalized.isBefore(_stripStartDate) || normalized.isAfter(stripEnd);
    final dateChanged = !RuDates.isSameDay(normalized, _selectedDate);

    if (!dateChanged && !outOfRange) return;

    _selectedDate = normalized;
    if (outOfRange) {
      _stripStartDate = normalized.subtract(const Duration(days: 2));
    }
    _safeNotify();

    unawaited(loadSelectedDay());
    if (outOfRange) {
      unawaited(loadStripCounts());
    }
  }

  void selectFilter(ScheduleFilter filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    _safeNotify();
  }

  void selectChartIndex(int index) {
    if (_selectedChartIndex == index) return;
    _selectedChartIndex = index;
    _safeNotify();
  }

  Future<void> createAppointment({
    required BookingMode mode,
    String? serviceId,
    int? durationMinutes,
    required String time,
    String guestName = '',
    String guestPhone = '',
    String note = '',
  }) async {
    final empId = bookingEmployeeId;
    if (empId == null || empId.isEmpty) {
      throw const ApiError(
        message: 'Не удалось определить сотрудника для создания записи',
      );
    }

    await _repository.createAppointment(
      employeeId: empId,
      date: _selectedDate,
      time: time,
      mode: mode,
      serviceId: serviceId,
      durationMinutes: durationMinutes,
      clientName: guestName,
      clientPhone: guestPhone,
      comment: note,
    );

    _statusFilter = ScheduleFilter.all;
    await Future.wait([
      loadSelectedDay(),
      loadStripCounts(),
      loadWeeklyAnalytics(),
    ]);
  }

  Future<void> updateAppointmentStatus(
    String id,
    AppointmentStatus status,
  ) async {
    await _repository.changeAppointmentStatus(
      appointmentId: id,
      status: status,
    );
    await Future.wait([
      loadSelectedDay(),
      loadStripCounts(),
      loadWeeklyAnalytics(),
    ]);
  }

  Future<void> deleteAppointment(String id) async {
    await _repository.deleteAppointment(id);
    await Future.wait([
      loadSelectedDay(),
      loadStripCounts(),
      loadWeeklyAnalytics(),
    ]);
  }

  Future<void> toggleServiceActive(String serviceId) async {
    if (!_canManageCompany) {
      throw const ApiError(
        message: 'Управлять услугами может только администратор или владелец',
      );
    }
    final idx = _services.indexWhere((s) => s.id == serviceId);
    if (idx == -1) return;
    final current = _services[idx];
    final next = !current.active;

    await _repository.updateServiceActive(current, next);
    await loadServices();
  }

  Future<void> addService({
    required String name,
    required int priceTjs,
    required int durationMinutes,
    String? description,
  }) async {
    if (!_canManageCompany) {
      throw const ApiError(
        message: 'Добавлять услуги может только администратор или владелец',
      );
    }
    final empIds = [?_currentUserId];
    await _repository.createService(
      name: name,
      priceTjs: math.max(0, priceTjs),
      durationMinutes: math.max(5, durationMinutes),
      description: description,
      employeeIds: empIds,
    );
    await loadServices();
  }

  Future<void> updateService({
    required ServiceItem service,
    required String name,
    required int priceTjs,
    required int durationMinutes,
    required bool isActive,
    String? description,
  }) async {
    if (!_canManageCompany) {
      throw const ApiError(
        message: 'Редактировать услуги может только администратор или владелец',
      );
    }
    await _repository.updateService(
      service: service,
      name: name,
      priceTjs: math.max(0, priceTjs),
      durationMinutes: math.max(5, durationMinutes),
      isActive: isActive,
      description: description,
    );
    await loadServices();
  }

  Future<void> deleteService(String serviceId) async {
    if (!_canManageCompany) {
      throw const ApiError(
        message: 'Удалять услуги может только администратор или владелец',
      );
    }
    await _repository.deleteService(serviceId);
    await loadServices();
  }

  Future<void> setOnlineBookingEnabled(bool enabled) async {
    final details = _employeeDetails;
    if (details == null) {
      throw const ApiError(
        message: 'Менять онлайн-запись может только администратор или владелец',
      );
    }
    _isSavingSchedule = true;
    _safeNotify();
    try {
      await _repository.updateEmployee(
        employee: details,
        workDays: _workSchedule,
        onlineBooking: enabled,
      );
      _employeeDetails = details.copyWith(onlineBooking: enabled);
      _onlineBookingEnabled = enabled;
    } finally {
      _isSavingSchedule = false;
      _safeNotify();
    }
  }

  Future<void> toggleWorkDay(int index) async {
    final details = _employeeDetails;
    if (details == null || index < 0 || index >= _workSchedule.length) {
      throw const ApiError(
        message: 'Менять график работы может только администратор или владелец',
      );
    }
    final next = List<WorkDay>.from(_workSchedule);
    next[index] = next[index].copyWith(isOpen: !next[index].isOpen);
    if (next.every((d) => !d.isOpen)) {
      throw const ApiError(
        message: 'Оставьте хотя бы один рабочий день в графике',
      );
    }
    await _saveSchedule(details, next);
  }

  /// Редактирование статуса и рабочих интервалов дня (с опцией применить ко всем рабочим дням).
  Future<void> updateWorkDay({
    required int index,
    required bool isOpen,
    required List<TimeRangeMinutes> intervals,
    bool applyToAllOpenDays = false,
  }) async {
    final details = _employeeDetails;
    if (details == null || index < 0 || index >= _workSchedule.length) {
      throw const ApiError(
        message: 'Менять график работы может только администратор или владелец',
      );
    }

    var sorted = const <TimeRangeMinutes>[];
    if (isOpen) {
      if (intervals.isEmpty) {
        throw const ApiError(message: 'Добавьте хотя бы один рабочий интервал');
      }
      for (final r in intervals) {
        if (r.start >= r.end) {
          throw const ApiError(
            message: 'Время начала должно быть раньше времени окончания',
          );
        }
      }
      sorted = List<TimeRangeMinutes>.from(intervals)
        ..sort((a, b) => a.start.compareTo(b.start));
      for (var i = 1; i < sorted.length; i++) {
        if (sorted[i].start < sorted[i - 1].end) {
          throw ApiError(
            message:
                'Интервалы ${sorted[i - 1].pretty} и ${sorted[i].pretty} пересекаются',
          );
        }
      }
    }

    final next = List<WorkDay>.from(_workSchedule);
    next[index] = next[index].copyWith(isOpen: isOpen, intervals: sorted);

    if (isOpen && applyToAllOpenDays) {
      for (var i = 0; i < next.length; i++) {
        if (next[i].isOpen) {
          next[i] = next[i].copyWith(isOpen: true, intervals: sorted);
        }
      }
    }

    if (next.every((d) => !d.isOpen)) {
      throw const ApiError(
        message: 'Оставьте хотя бы один рабочий день в графике',
      );
    }
    await _saveSchedule(details, next);
  }

  /// Сохраняет весь недельный график одним запросом (как в `app_business`).
  Future<void> saveWorkSchedule(List<WorkDay> nextDays) async {
    final details = _employeeDetails;
    if (details == null || nextDays.length != 7) {
      throw const ApiError(
        message: 'Менять график работы может только администратор или владелец',
      );
    }
    if (nextDays.every((d) => !d.isOpen || d.intervals.isEmpty)) {
      throw const ApiError(
        message: 'Включите хотя бы один рабочий день в графике',
      );
    }
    await _saveSchedule(details, nextDays);
  }

  Future<void> applyWorkPreset(WorkSchedulePreset preset) async {
    final details = _employeeDetails;
    if (details == null || _workSchedule.length != 7) {
      throw const ApiError(
        message: 'Менять график работы может только администратор или владелец',
      );
    }
    final next = List<WorkDay>.generate(7, (i) {
      final isOpen = switch (preset) {
        WorkSchedulePreset.fiveTwo => i < 5,
        WorkSchedulePreset.sixOne => i < 6,
        WorkSchedulePreset.everyDay => true,
      };
      return _workSchedule[i].copyWith(isOpen: isOpen);
    });
    await _saveSchedule(details, next);
  }

  Future<void> _saveSchedule(
    EmployeeDetails details,
    List<WorkDay> nextDays,
  ) async {
    _isSavingSchedule = true;
    _safeNotify();
    try {
      await _repository.updateEmployee(
        employee: details,
        workDays: nextDays,
        onlineBooking: _onlineBookingEnabled,
      );
      _employeeDetails = details.copyWith(workDays: nextDays);
      _workSchedule = nextDays;
      unawaited(loadSelectedDay());
    } finally {
      _isSavingSchedule = false;
      _safeNotify();
    }
  }

  Future<void> loadUnreadNotificationsCount() async {
    if (_currentUserId == null) return;
    try {
      final counts = await _repository.fetchUnreadNotificationCounts();
      if (_disposed) return;
      _unreadNotificationCounts = counts;
      _safeNotify();
    } catch (_) {
      // Временная сетевая ошибка не сбрасывает текущий бейдж.
    }
  }

  Future<NotificationsPage> fetchNotifications({
    int page = 1,
    String? category = NotificationItem.recordsCategory,
  }) async {
    final result = await _repository.fetchNotifications(
      page: page,
      category: category,
    );
    if (category != NotificationItem.recordsCategory) return result;
    return NotificationsPage(
      items: result.items
          .where((item) => item.isRecordNotification)
          .toList(growable: false),
      currentPage: result.currentPage,
      lastPage: result.lastPage,
      total: result.total,
    );
  }

  Future<void> markNotificationRead(NotificationItem item) async {
    if (item.isRead) return;
    final next = Map<String, int>.from(_unreadNotificationCounts);
    if ((next['all'] ?? 0) > 0) next['all'] = next['all']! - 1;
    final cat = item.category ?? NotificationItem.recordsCategory;
    if ((next[cat] ?? 0) > 0) next[cat] = next[cat]! - 1;
    _unreadNotificationCounts = next;
    _safeNotify();

    try {
      await _repository.markNotificationRead(item.id);
    } catch (_) {
      unawaited(loadUnreadNotificationsCount());
    }
  }

  Future<void> markAllNotificationsRead() async {
    _unreadNotificationCounts = {
      for (final key in _unreadNotificationCounts.keys) key: 0,
      'all': 0,
      NotificationItem.recordsCategory: 0,
    };
    _safeNotify();
    try {
      await _repository.markAllNotificationsRead();
    } on ApiError {
      unawaited(loadUnreadNotificationsCount());
      rethrow;
    }
  }
}
