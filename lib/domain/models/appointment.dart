import 'package:flutter/foundation.dart';
import 'package:sabt/app/theme/sabt_colors.dart';
import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/utils/ru_dates.dart';

enum AppointmentStatus {
  pending('pending', 'В ожидании', 'Дар интизорӣ'),
  inProgress('in_progress', 'В процессе', 'Дар раванд'),
  completed('completed', 'Выполнен', 'Иҷро шуд'),
  cancelled('cancelled', 'Отменён', 'Бекор шуд'),
  noShow('no_show', 'Не явился', 'Наомад'),
  quick('pending', 'Быстрая запись', 'Сабти зуд');

  const AppointmentStatus(this.apiValue, this.label, this.labelTg);

  final String apiValue;
  final String label;
  final String labelTg;

  String labelFor(AppLanguage lang) => lang.isTajik ? labelTg : label;

  static AppointmentStatus fromApi(String? status, {bool isQuick = false}) {
    final parsed = switch (status) {
      'in_progress' || 'inProgress' => AppointmentStatus.inProgress,
      'completed' || 'done' => AppointmentStatus.completed,
      'cancelled' || 'canceled' => AppointmentStatus.cancelled,
      'no_show' || 'noShow' => AppointmentStatus.noShow,
      _ => AppointmentStatus.pending,
    };
    if (isQuick && parsed == AppointmentStatus.pending) {
      return AppointmentStatus.quick;
    }
    return parsed;
  }

  StatusPalette palette(SabtColors colors) => switch (this) {
    AppointmentStatus.pending => colors.statusPending,
    AppointmentStatus.inProgress => colors.statusInProgress,
    AppointmentStatus.completed => colors.statusCompleted,
    AppointmentStatus.cancelled => colors.statusCancelled,
    AppointmentStatus.noShow => colors.statusNoShow,
    AppointmentStatus.quick => colors.statusQuick,
  };

  /// Статусы, доступные для смены в 1 касание в деталях записи.
  static const selectable = [
    AppointmentStatus.pending,
    AppointmentStatus.completed,
    AppointmentStatus.cancelled,
  ];
}

enum ScheduleFilter {
  free('Свободные окна', 'Вақтҳои холӣ'),
  all('Все', 'Ҳама');

  const ScheduleFilter(this.label, this.labelTg);

  final String label;
  final String labelTg;

  String labelFor(AppLanguage lang) => lang.isTajik ? labelTg : label;
}

enum BookingMode {
  standard('С именем', 'Бо ном'),
  quick('Быстрая (без имени)', 'Зуд (бе ном)');

  const BookingMode(this.label, this.labelTg);

  final String label;
  final String labelTg;

  String labelFor(AppLanguage lang) => lang.isTajik ? labelTg : label;
}

@immutable
class Appointment {
  const Appointment({
    required this.id,
    required this.employeeId,
    required this.dayKey,
    required this.startMinutes,
    required this.time,
    required this.clientName,
    required this.phone,
    required this.serviceId,
    required this.serviceName,
    required this.durationMinutes,
    required this.priceTjs,
    required this.status,
    required this.source,
    this.isQuick = false,
    this.note = '',
  });

  final String id;
  final String employeeId;
  final String dayKey;
  final int startMinutes;
  final String time;
  final String clientName;
  final String phone;
  final String serviceId;
  final String serviceName;
  final int durationMinutes;
  final int priceTjs;
  final AppointmentStatus status;
  final String source;
  final bool isQuick;
  final String note;

  int get endMinutes => startMinutes + durationMinutes;

  bool get countsAsActive =>
      status != AppointmentStatus.cancelled &&
      status != AppointmentStatus.noShow;

  bool get occupiesSlot =>
      status != AppointmentStatus.cancelled &&
      status != AppointmentStatus.noShow;

  String sourceFor(AppLanguage lang) {
    if (!lang.isTajik) return source;
    return switch (source) {
      'Быстрая' => 'Зуд',
      'Вручную' => 'Дастӣ',
      _ => source,
    };
  }

  String clientNameFor(AppLanguage lang) {
    if (!lang.isTajik) return clientName;
    return switch (clientName) {
      'Гость (быстрая запись)' => 'Меҳмон (сабти зуд)',
      'Гость' => 'Меҳмон',
      _ => clientName,
    };
  }

  String serviceNameFor(AppLanguage lang) {
    if (!lang.isTajik) return serviceName;
    return switch (serviceName) {
      'Быстрая запись' => 'Сабти зуд',
      'Услуга' => 'Хизматрасонӣ',
      _ => serviceName,
    };
  }

  Appointment copyWith({AppointmentStatus? status}) {
    return Appointment(
      id: id,
      employeeId: employeeId,
      dayKey: dayKey,
      startMinutes: startMinutes,
      time: time,
      clientName: clientName,
      phone: phone,
      serviceId: serviceId,
      serviceName: serviceName,
      durationMinutes: durationMinutes,
      priceTjs: priceTjs,
      status: status ?? this.status,
      source: source,
      isQuick: isQuick,
      note: note,
    );
  }

  factory Appointment.fromTimetableJson(
    Map<String, dynamic> json, {
    required String fallbackEmployeeId,
    required String fallbackDayKey,
  }) {
    final salonClient = _asMap(json['companyClient']);
    final user = salonClient ?? _asMap(json['user']) ?? _asMap(json['client']);
    final serviceMap = _asMap(json['service']);
    final servicesList = _asMapList(json['services']);
    final employeeMap = _asMap(json['employee']);

    final isQuick = json['type']?.toString() == 'quick';
    final parsedDate = _parseDate(json['datetime'] ?? json['startTime']);
    final dayKey = parsedDate != null
        ? RuDates.key(parsedDate)
        : fallbackDayKey;
    final startMinutes = parsedDate != null
        ? parsedDate.hour * 60 + parsedDate.minute
        : _startMinutesFromRange(json['timeRange']) ?? 0;
    final time =
        '${(startMinutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(startMinutes % 60).toString().padLeft(2, '0')}';

    final duration =
        _asInt(json['serviceTime']) ??
        _durationFromRange(json['timeRange']) ??
        30;

    final serviceNames = servicesList
        .map((s) => s['name']?.toString().trim() ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
    final serviceName = serviceNames.isNotEmpty
        ? serviceNames.join(' + ')
        : (serviceMap?['name']?.toString().trim().isNotEmpty == true
              ? serviceMap!['name'].toString().trim()
              : (isQuick ? 'Быстрая запись' : 'Услуга'));
    final firstServiceId = servicesList.isNotEmpty
        ? servicesList.first['id']?.toString() ?? ''
        : (serviceMap?['id']?.toString() ?? '');

    final rawName = user?['name']?.toString().trim() ?? '';
    final rawPhone = user?['phone']?.toString().trim() ?? '';
    final clientName = rawName.isNotEmpty
        ? rawName
        : (rawPhone.isNotEmpty
              ? rawPhone
              : (isQuick ? 'Гость (быстрая запись)' : 'Гость'));

    final amount =
        _asInt(json['amount']) ??
        servicesList.fold<int>(0, (sum, s) => sum + (_asInt(s['price']) ?? 0));

    final rawSource = json['source']?.toString();
    final sourceLabel = switch (rawSource) {
      'client' || 'widget' => 'sabt.tj',
      'dashboard' || 'mobile' => isQuick ? 'Быстрая' : 'Вручную',
      'instagram' => 'Instagram',
      'whatsapp' => 'WhatsApp',
      'telegram' => 'Telegram',
      _ => isQuick ? 'Быстрая' : 'Sabt',
    };

    return Appointment(
      id: json['id']?.toString() ?? '',
      employeeId: employeeMap?['id']?.toString() ?? fallbackEmployeeId,
      dayKey: dayKey,
      startMinutes: startMinutes,
      time: time,
      clientName: clientName,
      phone: rawPhone,
      serviceId: firstServiceId,
      serviceName: serviceName,
      durationMinutes: duration,
      priceTjs: amount,
      status: AppointmentStatus.fromApi(
        json['status']?.toString(),
        isQuick: isQuick,
      ),
      source: sourceLabel,
      isQuick: isQuick,
      note: json['comment']?.toString().trim() ?? '',
    );
  }
}

Map<String, dynamic>? _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

List<Map<String, dynamic>> _asMapList(Object? value) => value is List
    ? value
          .whereType<Map<Object?, Object?>>()
          .map(Map<String, dynamic>.from)
          .toList()
    : const [];

int? _asInt(Object? value) => switch (value) {
  int v => v,
  num v => v.round(),
  String v => int.tryParse(v) ?? double.tryParse(v)?.round(),
  _ => null,
};

DateTime? _parseDate(Object? value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value.toString());
  if (parsed == null) return null;
  return parsed.isUtc ? parsed.toLocal() : parsed;
}

int? _startMinutesFromRange(Object? value) {
  final match = RegExp(r'(\d{1,2}):(\d{2})')
      .firstMatch(value?.toString() ?? '');
  if (match == null) return null;
  return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
}

int? _durationFromRange(Object? value) {
  final match = RegExp(r'(\d{1,2}):(\d{2})\s*[-–]\s*(\d{1,2}):(\d{2})')
      .firstMatch(value?.toString() ?? '');
  if (match == null) return null;
  final start = int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
  final end = int.parse(match.group(3)!) * 60 + int.parse(match.group(4)!);
  return end > start ? end - start : null;
}
