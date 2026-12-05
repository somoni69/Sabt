import 'package:dio/dio.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/network/safe_parser.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/domain/models/notification_item.dart';
import 'package:sabt/domain/models/studio_models.dart';

/// Репозиторий реальных данных Sabt БД (`https://api.sabt.tj/api`).
class StudioApiRepository {
  StudioApiRepository({required this._dio});

  final Dio _dio;

  /// `GET /mobile/appointments?date=YYYY-MM-DD` — мастера, их графики и записи дня.
  Future<List<MasterTimetable>> fetchDayTimetable(DateTime date) async {
    final dayKey = RuDates.key(date);
    try {
      final response = await _dio.get<dynamic>(
        '/mobile/appointments',
        queryParameters: {'date': dayKey},
      );
      final list = SafeParser.list(response.safeMap, 'data');
      return [
        for (final item in list)
          if (item is Map)
            MasterTimetable.fromJson(
              Map<String, dynamic>.from(item),
              dayKey: dayKey,
            ),
      ];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `GET /mobile/appointments/counts?from=...&to=...` — количество записей по дням.
  Future<Map<String, int>> fetchAppointmentCounts({
    required DateTime from,
    required DateTime to,
    String? employeeId,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/mobile/appointments/counts',
        queryParameters: {
          'from': RuDates.key(from),
          'to': RuDates.key(to),
          'employeeId': ?employeeId,
        },
      );
      final data = SafeParser.map(response.safeMap, 'data');
      return {
        for (final entry in data.entries)
          entry.key: (entry.value is num)
              ? (entry.value as num).toInt()
              : (int.tryParse('${entry.value}') ?? 0),
      };
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `POST /mobile/appointments` — создание обычной или быстрой записи в БД.
  Future<String> createAppointment({
    required String employeeId,
    required DateTime date,
    required String time,
    required BookingMode mode,
    String? serviceId,
    int? durationMinutes,
    String? clientName,
    String? clientPhone,
    String? comment,
  }) async {
    final cleanName = clientName?.trim();
    final cleanPhone = clientPhone?.replaceAll(' ', '').trim();
    final cleanComment = comment?.trim();
    final hasService = serviceId != null && serviceId.isNotEmpty;

    final payload = <String, dynamic>{
      'employeeId': employeeId,
      'datetime': '${RuDates.key(date)}T$time:00',
      'type': mode == BookingMode.quick ? 'quick' : 'regular',
      'status': 'pending',
      'notifyClient': mode != BookingMode.quick,
      if (hasService) 'serviceIds': [serviceId],
      if (hasService) 'serviceId': serviceId,
      if (durationMinutes != null && durationMinutes > 0)
        'serviceTime': durationMinutes,
      if (mode == BookingMode.standard &&
          cleanName != null &&
          cleanName.isNotEmpty)
        'clientName': cleanName,
      if (mode == BookingMode.standard &&
          cleanPhone != null &&
          cleanPhone.isNotEmpty)
        'clientPhone': cleanPhone,
      if (cleanComment != null && cleanComment.isNotEmpty)
        'comment': cleanComment,
    };

    try {
      final response = await _dio.post<dynamic>(
        '/mobile/appointments',
        data: payload,
      );
      final map = response.safeMap;
      final data = map['data'];
      if (data is Map && data['id'] != null) return data['id'].toString();
      return data?.toString() ?? '';
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `PATCH /mobile/appointments/{id}/change-status` — смена статуса записи в БД.
  Future<void> changeAppointmentStatus({
    required String appointmentId,
    required AppointmentStatus status,
  }) async {
    try {
      await _dio.patch<dynamic>(
        '/mobile/appointments/$appointmentId/change-status',
        data: {'status': status.apiValue, 'notifyClient': false},
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `DELETE /mobile/appointments/{id}` — удаление записи из БД.
  Future<void> deleteAppointment(String appointmentId) async {
    try {
      await _dio.delete<dynamic>('/mobile/appointments/$appointmentId');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `GET /mobile/v2/analytics?period=week|month&date=YYYY-MM-DD` — реальная выручка.
  Future<WeeklyAnalyticsSummary> fetchAnalytics({
    required DateTime date,
    AnalyticsPeriod period = AnalyticsPeriod.week,
    String? employeeId,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/mobile/v2/analytics',
        queryParameters: {
          'period': period.apiValue,
          'date': RuDates.key(date),
          'employeeId': ?employeeId,
        },
      );
      final data = SafeParser.map(response.safeMap, 'data');
      final revenueMap = SafeParser.map(data, 'revenue');
      final rawTotal = revenueMap['value'];
      final total = rawTotal is num
          ? rawTotal.round()
          : (double.tryParse('$rawTotal')?.round() ?? 0);

      final chartList = SafeParser.list(data, 'chart');
      final points = <DailyRevenuePoint>[];
      for (final raw in chartList) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        final rawDate = item['date']?.toString() ?? '';
        final parsed = DateTime.tryParse(rawDate);
        if (parsed == null) continue;
        final revRaw = item['revenue'];
        final rev = revRaw is num
            ? revRaw.round()
            : (double.tryParse('$revRaw')?.round() ?? 0);
        final recRaw = item['records'];
        final rec = recRaw is num
            ? recRaw.toInt()
            : int.tryParse('$recRaw') ?? 0;

        points.add(
          DailyRevenuePoint(
            dateKey: RuDates.key(parsed),
            shortDay: period == AnalyticsPeriod.month
                ? '${parsed.day}'
                : RuDates.weekdayShort(parsed),
            label: RuDates.weekdayDayMonth(parsed),
            revenue: rev,
            records: rec,
            isOff: item['off'] == true,
            isFuture: item['future'] == true,
          ),
        );
      }

      return WeeklyAnalyticsSummary(totalRevenue: total, points: points);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `GET /mobile/v2/analytics?period=week&date=YYYY-MM-DD` — реальная выручка за неделю.
  Future<WeeklyAnalyticsSummary> fetchWeeklyAnalytics({
    required DateTime date,
    String? employeeId,
  }) => fetchAnalytics(date: date, employeeId: employeeId);

  /// Загрузка услуг компании (`GET /mobile/services` для админов, `GET /mobile/services/list` для мастеров).
  Future<List<ServiceItem>> fetchServices({
    required bool canManageServices,
  }) async {
    try {
      final path = canManageServices
          ? '/mobile/services'
          : '/mobile/services/list';
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: canManageServices ? const {'perPage': 100} : null,
      );
      final list = SafeParser.list(response.safeMap, 'data');
      return [
        for (final item in list)
          if (item is Map)
            ServiceItem.fromJson(Map<String, dynamic>.from(item)),
      ];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `POST /mobile/services` — добавление новой услуги в БД.
  Future<void> createService({
    required String name,
    required int priceTjs,
    required int durationMinutes,
    String? description,
    List<String> employeeIds = const [],
  }) async {
    try {
      final form = FormData();
      form.fields
        ..add(MapEntry('name', name.trim()))
        ..add(MapEntry('price', '$priceTjs'))
        ..add(MapEntry('time', '$durationMinutes'))
        ..add(const MapEntry('isActive', '1'));
      final cleanDesc = description?.trim();
      if (cleanDesc != null && cleanDesc.isNotEmpty) {
        form.fields.add(MapEntry('description', cleanDesc));
      }
      for (final empId in employeeIds) {
        if (empId.isNotEmpty) {
          form.fields.add(MapEntry('employeeIds[]', empId));
        }
      }
      await _dio.post<dynamic>('/mobile/services', data: form);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `POST /mobile/services/{id}` (`_method: PUT`) — обновление услуги в БД.
  Future<void> updateService({
    required ServiceItem service,
    required String name,
    required int priceTjs,
    required int durationMinutes,
    required bool isActive,
    String? description,
  }) async {
    try {
      final form = FormData();
      form.fields
        ..add(const MapEntry('_method', 'PUT'))
        ..add(MapEntry('name', name.trim()))
        ..add(MapEntry('price', '$priceTjs'))
        ..add(MapEntry('time', '$durationMinutes'))
        ..add(MapEntry('isActive', isActive ? '1' : '0'));
      final desc = description ?? service.description;
      if (desc != null && desc.trim().isNotEmpty) {
        form.fields.add(MapEntry('description', desc.trim()));
      }
      for (final empId in service.employeeIds) {
        if (empId.isNotEmpty) {
          form.fields.add(MapEntry('employeeIds[]', empId));
        }
      }
      await _dio.post<dynamic>('/mobile/services/${service.id}', data: form);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// Переключение активности услуги в БД.
  Future<void> updateServiceActive(ServiceItem service, bool isActive) =>
      updateService(
        service: service,
        name: service.name,
        priceTjs: service.priceTjs,
        durationMinutes: service.durationMinutes,
        isActive: isActive,
      );

  /// `DELETE /mobile/services/{id}` — удаление услуги из БД.
  Future<void> deleteService(String serviceId) async {
    try {
      await _dio.delete<dynamic>('/mobile/services/$serviceId');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `GET /mobile/employees/{id}` — полная карточка сотрудника с графиком и флагом `onlineBooking`.
  Future<EmployeeDetails> fetchEmployeeDetails(String employeeId) async {
    try {
      final response = await _dio.get<dynamic>('/mobile/employees/$employeeId');
      final data = SafeParser.map(response.safeMap, 'data');
      return EmployeeDetails.fromJson(data);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `GET /mobile/my-schedule` — собственный график для обычного сотрудника.
  Future<List<WorkDay>> fetchMySchedule() async {
    try {
      final response = await _dio.get<dynamic>('/mobile/my-schedule');
      final map = response.safeMap;
      return WorkDay.listFromScheduleJson(map['data']);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `POST /mobile/employees/{id}` (`_method: PUT`) — сохранение графика работы и флага `onlineBooking` в БД.
  Future<void> updateEmployee({
    required EmployeeDetails employee,
    required List<WorkDay> workDays,
    required bool onlineBooking,
  }) async {
    try {
      final scheduleMap = WorkDay.toScheduleMap(workDays);
      final form = FormData();
      form.fields
        ..add(const MapEntry('_method', 'PUT'))
        ..add(MapEntry('name', employee.name))
        ..add(MapEntry('phone', employee.phone.replaceAll(' ', '')))
        ..add(MapEntry('isActive', employee.isActive ? '1' : '0'))
        ..add(MapEntry('onlineBooking', onlineBooking ? '1' : '0'));

      if (employee.specialty != null && employee.specialty!.isNotEmpty) {
        form.fields.add(MapEntry('specialty', employee.specialty!));
      }
      if (employee.description != null && employee.description!.isNotEmpty) {
        form.fields.add(MapEntry('description', employee.description!));
      }
      if (employee.chatId != null && employee.chatId!.isNotEmpty) {
        form.fields.add(MapEntry('chatId', employee.chatId!));
      }
      if (employee.roleName == 'admin' || employee.roleName == 'employee') {
        form.fields.add(MapEntry('role', employee.roleName!));
      }
      for (final sId in employee.serviceIds) {
        form.fields.add(MapEntry('serviceIds[]', sId));
      }
      scheduleMap.forEach((dayKey, intervals) {
        for (var i = 0; i < intervals.length; i++) {
          form.fields.add(MapEntry('schedule[$dayKey][$i]', intervals[i]));
        }
      });

      await _dio.post<dynamic>('/mobile/employees/${employee.id}', data: form);
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `GET /dashboard/notifications?page=...&category=...` — лента уведомлений из БД.
  Future<NotificationsPage> fetchNotifications({
    int page = 1,
    String? category,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/dashboard/notifications',
        queryParameters: {'page': page, 'category': ?category},
      );
      final map = response.safeMap;
      final rawList = SafeParser.list(map, 'data');
      final meta = SafeParser.map(map, 'meta');
      final items = [
        for (final item in rawList)
          if (item is Map)
            NotificationItem.fromJson(Map<String, dynamic>.from(item)),
      ];
      return NotificationsPage(
        items: items,
        currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
        lastPage: (meta['last_page'] as num?)?.toInt() ?? page,
        total: (meta['total'] as num?)?.toInt() ?? items.length,
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `GET /dashboard/notifications/counts` — непрочитанные по категориям.
  Future<Map<String, int>> fetchUnreadNotificationCounts() async {
    try {
      final response = await _dio.get<dynamic>(
        '/dashboard/notifications/counts',
      );
      final data = SafeParser.map(response.safeMap, 'data');
      return {
        for (final entry in data.entries)
          entry.key: (entry.value is num)
              ? (entry.value as num).toInt()
              : (int.tryParse('${entry.value}') ?? 0),
      };
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    } on FormatException catch (error) {
      throw ApiError(message: error.message);
    }
  }

  /// `POST /dashboard/notifications/read` — отметить одно уведомление прочитанным.
  Future<void> markNotificationRead(String id) async {
    try {
      await _dio.post<dynamic>(
        '/dashboard/notifications/read',
        data: {'id': id},
      );
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }

  /// `POST /dashboard/notifications/all-read` — отметить все уведомления прочитанными.
  Future<void> markAllNotificationsRead() async {
    try {
      await _dio.post<dynamic>('/dashboard/notifications/all-read');
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }
}
