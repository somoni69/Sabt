import 'dart:convert';

import 'package:dio/dio.dart';

/// Локальный HTTP-адаптер для тестов, эмулирующий реальные эндпоинты Sabt API.
class FakeSabtBackend implements HttpClientAdapter {
  FakeSabtBackend({
    this.employeeId = 'emp-1',
    this.employeeName = 'Фарзод Сафаров',
    this.employeePhone = '+992935124018',
    this.companyName = 'Студия Сабт',
    this.companySlug = 'sabt-real',
    this.companyAddress = 'Душанбе',
    this.onlineBooking = true,
    Map<String, List<String>>? schedule,
    List<Map<String, dynamic>>? services,
    Map<String, List<Map<String, dynamic>>>? appointmentsByDay,
    List<Map<String, dynamic>>? weeklyChart,
    List<Map<String, dynamic>>? monthlyChart,
  }) : schedule =
           schedule ??
           {
             'monday': ['09:00-19:00'],
             'tuesday': ['09:00-19:00'],
             'wednesday': ['09:00-19:00'],
             'thursday': ['09:00-19:00'],
             'friday': ['09:00-19:00'],
             'saturday': ['10:00-18:00'],
           },
       services =
           services ??
           [
             {
               'id': 'svc-1',
               'name': 'Мужская стрижка',
               'price': 80,
               'time': 45,
               'isActive': true,
               'employeeIds': [employeeId],
             },
             {
               'id': 'svc-2',
               'name': 'Стрижка + борода',
               'price': 120,
               'time': 60,
               'isActive': true,
               'employeeIds': [employeeId],
             },
             {
               'id': 'svc-3',
               'name': 'Оформление бороды',
               'price': 50,
               'time': 30,
               'isActive': true,
               'employeeIds': [employeeId],
             },
           ],
       appointmentsByDay =
           appointmentsByDay ??
           {
             '2026-12-03': [
               {
                 'id': 'appt-1',
                 'type': 'regular',
                 'status': 'completed',
                 'datetime': '2026-12-03T10:00:00',
                 'serviceTime': 45,
                 'amount': 80,
                 'source': 'client',
                 'companyClient': {
                   'name': 'Алишер Рахимов',
                   'phone': '+992901001122',
                 },
                 'services': [
                   {'id': 'svc-1', 'name': 'Мужская стрижка', 'price': 80},
                 ],
                 'comment': 'Коротко по бокам',
               },
               {
                 'id': 'appt-2',
                 'type': 'regular',
                 'status': 'in_progress',
                 'datetime': '2026-12-03T12:00:00',
                 'serviceTime': 60,
                 'amount': 120,
                 'source': 'mobile',
                 'companyClient': {
                   'name': 'Сиёвуш Каримов',
                   'phone': '+992902003344',
                 },
                 'services': [
                   {'id': 'svc-2', 'name': 'Стрижка + борода', 'price': 120},
                 ],
               },
               {
                 'id': 'appt-3',
                 'type': 'regular',
                 'status': 'pending',
                 'datetime': '2026-12-03T15:00:00',
                 'serviceTime': 30,
                 'amount': 50,
                 'source': 'client',
                 'companyClient': {
                   'name': 'Бехруз Назаров',
                   'phone': '+992903004455',
                 },
                 'services': [
                   {'id': 'svc-3', 'name': 'Оформление бороды', 'price': 50},
                 ],
               },
             ],
             '2026-12-04': [
               {
                 'id': 'appt-4',
                 'type': 'regular',
                 'status': 'pending',
                 'datetime': '2026-12-04T11:00:00',
                 'serviceTime': 45,
                 'amount': 80,
                 'source': 'client',
                 'companyClient': {
                   'name': 'Фируз Шарипов',
                   'phone': '+992904005566',
                 },
                 'services': [
                   {'id': 'svc-1', 'name': 'Мужская стрижка', 'price': 80},
                 ],
               },
             ],
           },
       weeklyChart =
           weeklyChart ??
           [
             {'date': '2026-12-01', 'revenue': 320, 'records': 4},
             {'date': '2026-12-02', 'revenue': 410, 'records': 5},
             {'date': '2026-12-03', 'revenue': 250, 'records': 3},
             {
               'date': '2026-12-04',
               'revenue': 80,
               'records': 1,
               'future': true,
             },
             {'date': '2026-12-05', 'revenue': 0, 'records': 0, 'future': true},
             {'date': '2026-12-06', 'revenue': 0, 'records': 0, 'off': true},
             {'date': '2026-12-07', 'revenue': 0, 'records': 0, 'future': true},
           ],
       monthlyChart =
           monthlyChart ??
           [
             {'date': '2026-12-01', 'revenue': 320, 'records': 4},
             {'date': '2026-12-02', 'revenue': 410, 'records': 5},
             {'date': '2026-12-03', 'revenue': 250, 'records': 3},
             {'date': '2026-12-04', 'revenue': 180, 'records': 2},
             {'date': '2026-12-05', 'revenue': 210, 'records': 3},
             {'date': '2026-12-06', 'revenue': 0, 'records': 0, 'off': true},
             {'date': '2026-12-07', 'revenue': 260, 'records': 3},
             {'date': '2026-12-08', 'revenue': 190, 'records': 2},
             {'date': '2026-12-09', 'revenue': 300, 'records': 4},
             {'date': '2026-12-10', 'revenue': 150, 'records': 2},
             {'date': '2026-12-11', 'revenue': 120, 'records': 1},
             {'date': '2026-12-12', 'revenue': 90, 'records': 1},
           ],
       notifications = [
         {
           'id': 'notif-1',
           'type': r'App\Notifications\NewAppointment',
           'category': 'records',
           'data': {
             'title': 'Новая запись',
             'message': 'Фируз Шарипов записался на 11:00',
             'kind': 'new_appointment',
             'appointmentId': 'appt-4',
             'appointmentDate': '2026-12-04',
             'appointmentTime': '11:00',
           },
           'read_at': null,
           'created_at': '2026-12-03T10:15:00',
         },
         {
           'id': 'notif-2',
           'type': r'App\Notifications\DaySummary',
           'category': 'analytics',
           'data': {
             'title': 'Итоги дня',
             'message': 'За вчера выполнено 5 записей на 410 TJS',
             'kind': 'day_summary',
           },
           'read_at': null,
           'created_at': '2026-12-02T21:00:00',
         },
         {
           'id': 'notif-3',
           'type': r'App\Notifications\AppointmentPresenceCheck',
           'category': 'records',
           'data': {
             'title': 'Проверка присутствия',
             'message': 'Клиент Алишер Рахимов пришёл на запись?',
             'kind': 'presence_check',
             'appointmentId': 'appt-1',
             'appointmentDate': '2026-12-03',
             'appointmentTime': '10:00',
           },
           'read_at': null,
           'created_at': '2026-12-03T10:45:00',
         },
         {
           'id': 'notif-4',
           'type': r'App\Notifications\MonthSummary',
           'category': 'analytics',
           'data': {
             'title': 'Итоги ноября',
             'message': 'Выручка 1 050 TJS, записей: 6, новых клиентов: 1',
             'kind': 'month_summary',
           },
           'read_at': null,
           'created_at': '2026-12-01T09:00:00',
         },
       ];

  final String employeeId;
  String employeeName;
  final String employeePhone;
  final String companyName;
  final String companySlug;
  final String companyAddress;
  bool onlineBooking;
  Map<String, List<String>> schedule;
  final List<Map<String, dynamic>> services;
  final Map<String, List<Map<String, dynamic>>> appointmentsByDay;
  final List<Map<String, dynamic>> weeklyChart;
  final List<Map<String, dynamic>> monthlyChart;
  final List<Map<String, dynamic>> notifications;

  final List<String> calls = <String>[];
  final List<String> analyticsPeriodsRequested = <String>[];
  int _idSeq = 100;

  Dio createDio() =>
      Dio(BaseOptions(baseUrl: 'https://api.sabt.tj/api'))
        ..httpClientAdapter = this;

  Map<String, dynamic> get userJson => {
    'id': employeeId,
    'name': employeeName,
    'phone': employeePhone,
    'company': {
      'id': 'comp-1',
      'name': companyName,
      'slug': companySlug,
      'additionalInfo': {'address': companyAddress},
    },
    'role': {'id': 1, 'name': 'superAdmin'},
    'isSuperAdmin': true,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    final path = options.path;
    final method = options.method;

    // --- Auth & Profile ---
    if (path == '/dashboard/auth/login-by-password' && method == 'POST') {
      return _json({'access_token': 'sanctum-token-123', 'user': userJson});
    }
    if (path == '/dashboard/profile/logout') {
      return _json({'message': 'ok'});
    }
    if (path == '/mobile/profile' && method == 'GET') {
      return _json({'data': userJson});
    }
    if (path == '/mobile/profile' && method == 'POST') {
      final fields = _extractFields(options.data);
      final updated = fields['name'];
      if (updated != null && updated.isNotEmpty) {
        employeeName = updated;
      }
      return _json({'data': userJson});
    }
    if (path == '/mobile/profile/sessions' && method == 'GET') {
      return _json({
        'data': [
          {
            'id': '10',
            'device_name': 'iPhone 15 Pro (iOS)',
            'platform': 'ios',
            'ip_address': '10.0.0.1',
            'is_current': true,
          },
        ],
      });
    }

    // --- Appointments ---
    if (path == '/mobile/appointments' && method == 'GET') {
      final dateKey = options.queryParameters['date']?.toString() ?? '';
      final list = appointmentsByDay[dateKey] ?? const [];
      return _json({
        'data': [
          {
            'id': employeeId,
            'name': employeeName,
            'specialty': 'Барбер',
            'schedule': schedule,
            'appointments': list,
          },
        ],
      });
    }

    if (path == '/mobile/appointments/counts' && method == 'GET') {
      final counts = <String, int>{};
      appointmentsByDay.forEach((dayKey, list) {
        final active = list.where((a) => a['status'] != 'cancelled').length;
        if (active > 0) counts[dayKey] = active;
      });
      return _json({'data': counts});
    }

    if (path == '/mobile/appointments' && method == 'POST') {
      final body = _asMap(options.data);
      final datetime = body['datetime']?.toString() ?? '';
      final dayKey = datetime.length >= 10 ? datetime.substring(0, 10) : '';
      final isQuick = body['type'] == 'quick';
      final serviceId = body['serviceId']?.toString();
      final matchedService = services.cast<Map<String, dynamic>?>().firstWhere(
        (s) => s?['id'] == serviceId,
        orElse: () => null,
      );
      final id = 'appt-${++_idSeq}';
      final created = <String, dynamic>{
        'id': id,
        'type': isQuick ? 'quick' : 'regular',
        'status': 'pending',
        'datetime': datetime,
        'serviceTime': body['serviceTime'] ?? matchedService?['time'] ?? 30,
        'amount': matchedService?['price'] ?? 0,
        'source': 'mobile',
        'companyClient': {
          'name': body['clientName'] ?? '',
          'phone': body['clientPhone'] ?? '',
        },
        if (matchedService != null) 'services': [matchedService],
        if (body['comment'] != null) 'comment': body['comment'],
      };
      appointmentsByDay.putIfAbsent(dayKey, () => []).add(created);
      return _json({'data': created}, statusCode: 201);
    }

    final statusMatch = RegExp(r'^/mobile/appointments/([^/]+)/change-status$')
        .firstMatch(path);
    if (statusMatch != null && method == 'PATCH') {
      final id = statusMatch.group(1)!;
      final body = _asMap(options.data);
      final nextStatus = body['status']?.toString() ?? 'pending';
      for (final list in appointmentsByDay.values) {
        for (final item in list) {
          if (item['id'] == id) {
            item['status'] = nextStatus;
          }
        }
      }
      return _json({'message': 'ok'});
    }

    final deleteMatch = RegExp(r'^/mobile/appointments/([^/]+)$')
        .firstMatch(path);
    if (deleteMatch != null && method == 'DELETE') {
      final id = deleteMatch.group(1)!;
      for (final list in appointmentsByDay.values) {
        list.removeWhere((item) => item['id'] == id);
      }
      return _json({'message': 'ok'});
    }

    // --- Analytics ---
    if (path == '/mobile/v2/analytics' && method == 'GET') {
      final period = options.queryParameters['period']?.toString() ?? 'week';
      analyticsPeriodsRequested.add(period);
      final chart = period == 'month' ? monthlyChart : weeklyChart;
      final total = chart.fold<int>(
        0,
        (sum, p) => sum + ((p['revenue'] as num?)?.toInt() ?? 0),
      );
      return _json({
        'data': {
          'revenue': {'value': total},
          'chart': chart,
        },
      });
    }

    // --- Services ---
    if ((path == '/mobile/services' || path == '/mobile/services/list') &&
        method == 'GET') {
      return _json({'data': services});
    }

    if (path == '/mobile/services' && method == 'POST') {
      final fields = _extractFields(options.data);
      services.add({
        'id': 'svc-${++_idSeq}',
        'name': fields['name'] ?? '',
        'description': fields['description'],
        'price': int.tryParse(fields['price'] ?? '0') ?? 0,
        'time': int.tryParse(fields['time'] ?? '30') ?? 30,
        'isActive': fields['isActive'] != '0',
        'employeeIds': [employeeId],
      });
      return _json({'message': 'created'}, statusCode: 201);
    }

    final serviceItemMatch = RegExp(r'^/mobile/services/([^/]+)$')
        .firstMatch(path);
    if (serviceItemMatch != null && method == 'POST') {
      final id = serviceItemMatch.group(1)!;
      final fields = _extractFields(options.data);
      for (final svc in services) {
        if (svc['id'] == id) {
          if (fields.containsKey('name')) svc['name'] = fields['name'];
          if (fields.containsKey('price')) {
            svc['price'] = int.tryParse(fields['price'] ?? '0') ?? svc['price'];
          }
          if (fields.containsKey('time')) {
            svc['time'] = int.tryParse(fields['time'] ?? '30') ?? svc['time'];
          }
          if (fields.containsKey('description')) {
            svc['description'] = fields['description'];
          }
          svc['isActive'] = fields['isActive'] != '0';
        }
      }
      return _json({'message': 'updated'});
    }

    if (serviceItemMatch != null && method == 'DELETE') {
      final id = serviceItemMatch.group(1)!;
      services.removeWhere((svc) => svc['id'] == id);
      return _json({'message': 'deleted'});
    }

    // --- Employee schedule & onlineBooking ---
    if (path == '/mobile/employees/$employeeId' && method == 'GET') {
      return _json({
        'data': {
          'id': employeeId,
          'name': employeeName,
          'phone': employeePhone,
          'schedule': schedule,
          'onlineBooking': onlineBooking,
          'isActive': true,
          'role': {'name': 'superAdmin'},
          'services': services,
        },
      });
    }

    if (path == '/mobile/my-schedule' && method == 'GET') {
      return _json({'data': schedule});
    }

    if (path == '/mobile/employees/$employeeId' && method == 'POST') {
      final fields = _extractFields(options.data);
      onlineBooking = fields['onlineBooking'] != '0';
      final nextSchedule = <String, List<String>>{};
      final scheduleRegex = RegExp(r'^schedule\[([^\]]+)\]\[\d+\]$');
      if (options.data is FormData) {
        for (final entry in (options.data as FormData).fields) {
          final match = scheduleRegex.firstMatch(entry.key);
          if (match != null) {
            nextSchedule
                .putIfAbsent(match.group(1)!, () => [])
                .add(entry.value);
          }
        }
      }
      if (nextSchedule.isNotEmpty) {
        schedule = nextSchedule;
      }
      return _json({'message': 'updated'});
    }

    // --- Notifications ---
    if (path == '/dashboard/notifications' && method == 'GET') {
      final category = options.queryParameters['category']?.toString();
      final filtered = category == null || category.isEmpty
          ? notifications
          : notifications.where((n) => n['category'] == category).toList();
      return _json({
        'data': filtered,
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'per_page': 12,
          'total': filtered.length,
        },
      });
    }

    if (path == '/dashboard/notifications/counts' && method == 'GET') {
      final unread = notifications.where((n) => n['read_at'] == null).toList();
      return _json({
        'success': true,
        'data': {
          'all': unread.length,
          'records': unread.where((n) => n['category'] == 'records').length,
          'analytics': unread.where((n) => n['category'] == 'analytics').length,
          'system': unread.where((n) => n['category'] == 'system').length,
        },
      });
    }

    if (path == '/dashboard/notifications/read' && method == 'POST') {
      final id = _asMap(options.data)['id']?.toString();
      for (final n in notifications) {
        if (n['id'] == id) n['read_at'] = '2026-12-03T12:00:00';
      }
      return _json({}, statusCode: 204);
    }

    if (path == '/dashboard/notifications/all-read' && method == 'POST') {
      for (final n in notifications) {
        n['read_at'] ??= '2026-12-03T12:00:00';
      }
      return _json({}, statusCode: 204);
    }

    return _json({'message': 'not found: $method $path'}, statusCode: 404);
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String && data.isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return const {};
  }

  Map<String, String> _extractFields(Object? data) {
    if (data is FormData) {
      return {for (final entry in data.fields) entry.key: entry.value};
    }
    final map = _asMap(data);
    return {for (final e in map.entries) e.key: e.value?.toString() ?? ''};
  }

  ResponseBody _json(Map<String, dynamic> body, {int statusCode = 200}) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
