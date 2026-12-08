import 'package:flutter/foundation.dart';
import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/domain/models/appointment.dart';

@immutable
class StudioProfile {
  const StudioProfile({
    required this.name,
    required this.city,
    required this.bookingPath,
    required this.bookingUrl,
  });

  static const empty = StudioProfile(
    name: '',
    city: '',
    bookingPath: '',
    bookingUrl: '',
  );

  final String name;
  final String city;
  final String bookingPath;
  final String bookingUrl;
}

@immutable
class BookingTimeSlot {
  const BookingTimeSlot({required this.time, required this.isBusy});

  final String time;
  final bool isBusy;
}

@immutable
class ScheduleDay {
  const ScheduleDay({
    required this.key,
    required this.dow,
    required this.dom,
    required this.label,
    this.isToday = false,
  });

  factory ScheduleDay.fromDate(DateTime date, {bool isToday = false}) {
    final normalized = RuDates.dateOnly(date);
    return ScheduleDay(
      key: RuDates.key(normalized),
      dow: RuDates.weekdayShort(normalized),
      dom: normalized.day,
      label: RuDates.weekdayDayMonth(normalized),
      isToday: isToday,
    );
  }

  final String key;
  final String dow;
  final int dom;
  final String label;
  final bool isToday;

  DateTime get date => RuDates.parseKey(key);

  String dowFor(AppLanguage lang) => RuDates.weekdayShort(date, lang: lang);

  String labelFor(AppLanguage lang) =>
      RuDates.weekdayDayMonth(date, lang: lang);
}

@immutable
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.priceTjs,
    required this.active,
    this.description,
    this.employeeIds = const [],
  });

  final String id;
  final String name;
  final int durationMinutes;
  final int priceTjs;
  final bool active;
  final String? description;
  final List<String> employeeIds;

  ServiceItem copyWith({bool? active}) {
    return ServiceItem(
      id: id,
      name: name,
      durationMinutes: durationMinutes,
      priceTjs: priceTjs,
      active: active ?? this.active,
      description: description,
      employeeIds: employeeIds,
    );
  }

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    int parseNum(Object? v) => switch (v) {
      int i => i,
      num n => n.round(),
      String s => int.tryParse(s) ?? double.tryParse(s)?.round() ?? 0,
      _ => 0,
    };

    final rawPrice = json['price'] ?? json['minPrice'] ?? json['maxPrice'];
    final activeRaw = json['isActive'];
    final active = activeRaw == null
        ? true
        : (activeRaw == true || activeRaw == 1 || activeRaw == '1');

    return ServiceItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      durationMinutes: parseNum(json['time']),
      priceTjs: parseNum(rawPrice),
      active: active,
      description: json['description']?.toString(),
      employeeIds:
          (json['employeeIds'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
    );
  }
}

enum WorkSchedulePreset {
  fiveTwo('5/2 (Пн–Пт)', '5/2 (Дш–Ҷм)'),
  sixOne('6/1 (Пн–Сб)', '6/1 (Дш–Шб)'),
  everyDay('Каждый день', 'Ҳар рӯз');

  const WorkSchedulePreset(this.label, this.labelTg);

  final String label;
  final String labelTg;

  String labelFor(AppLanguage lang) => lang.isTajik ? labelTg : label;
}

@immutable
class TimeRangeMinutes {
  const TimeRangeMinutes(this.start, this.end);

  final int start;
  final int end;

  String get formatted => '${formatMinutes(start)}-${formatMinutes(end)}';
  String get pretty => '${formatMinutes(start)} – ${formatMinutes(end)}';

  static String formatMinutes(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  static TimeRangeMinutes? tryParse(String raw) {
    final match = RegExp(
      r'^\s*(\d{1,2}):(\d{2})\s*[-–]\s*(\d{1,2}):(\d{2})\s*$',
    ).firstMatch(raw);
    if (match == null) return null;
    final start = int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
    var end = int.parse(match.group(3)!) * 60 + int.parse(match.group(4)!);
    if (end == 0 && start > 0) end = 24 * 60;
    if (end <= start) return null;
    return TimeRangeMinutes(start, end);
  }
}

@immutable
class WorkDay {
  const WorkDay({
    required this.apiKey,
    required this.dayName,
    required this.shortName,
    required this.isOpen,
    required this.fromTime,
    required this.toTime,
    this.intervals = const [],
  });

  static const apiKeys = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  static const dayNames = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];

  final String apiKey;
  final String dayName;
  final String shortName;
  final bool isOpen;
  final String fromTime;
  final String toTime;
  final List<TimeRangeMinutes> intervals;

  String get hoursLabel => hoursLabelFor(AppLanguage.ru);

  String hoursLabelFor(AppLanguage lang) {
    if (!isOpen) return lang.isTajik ? 'Истироҳат' : 'Выходной';
    if (intervals.isNotEmpty) {
      return intervals.map((r) => r.pretty).join(', ');
    }
    return '$fromTime – $toTime';
  }

  String dayNameFor(AppLanguage lang) {
    final idx = apiKeys.indexOf(apiKey);
    if (idx < 0) return dayName;
    return RuDates.weekdaysFullFor(lang)[idx];
  }

  String shortNameFor(AppLanguage lang) {
    final idx = apiKeys.indexOf(apiKey);
    if (idx < 0) return shortName;
    return RuDates.weekdaysShortFor(lang)[idx];
  }

  List<String> toApiIntervals() {
    if (!isOpen) return const [];
    if (intervals.isNotEmpty) {
      return intervals.map((e) => e.formatted).toList(growable: false);
    }
    return ['$fromTime-$toTime'];
  }

  WorkDay copyWith({bool? isOpen, List<TimeRangeMinutes>? intervals}) {
    final nextOpen = isOpen ?? this.isOpen;
    final List<TimeRangeMinutes> resolvedIntervals;
    if (!nextOpen) {
      resolvedIntervals = const [];
    } else if (intervals != null && intervals.isNotEmpty) {
      resolvedIntervals = List<TimeRangeMinutes>.from(intervals)
        ..sort((a, b) => a.start.compareTo(b.start));
    } else if (this.intervals.isNotEmpty) {
      resolvedIntervals = this.intervals;
    } else {
      final parsed = TimeRangeMinutes.tryParse('$fromTime-$toTime');
      resolvedIntervals = [?parsed];
    }

    final nextFrom = resolvedIntervals.isNotEmpty
        ? TimeRangeMinutes.formatMinutes(resolvedIntervals.first.start)
        : fromTime;
    final nextTo = resolvedIntervals.isNotEmpty
        ? TimeRangeMinutes.formatMinutes(resolvedIntervals.last.end)
        : toTime;

    return WorkDay(
      apiKey: apiKey,
      dayName: dayName,
      shortName: shortName,
      isOpen: nextOpen,
      fromTime: nextFrom,
      toTime: nextTo,
      intervals: resolvedIntervals,
    );
  }

  static List<WorkDay> listFromScheduleJson(Object? rawSchedule) {
    final map = rawSchedule is Map
        ? rawSchedule.map((k, v) => MapEntry(k.toString().toLowerCase(), v))
        : const <String, dynamic>{};

    return List<WorkDay>.generate(7, (i) {
      final key = apiKeys[i];
      final value = map[key];
      final rawList = value is List
          ? value
          : (value is String ? [value] : const <dynamic>[]);
      final parsed = <TimeRangeMinutes>[];
      for (final item in rawList) {
        final range = TimeRangeMinutes.tryParse(item.toString());
        if (range != null) parsed.add(range);
      }
      parsed.sort((a, b) => a.start.compareTo(b.start));

      final isOpen = parsed.isNotEmpty;
      final fromTime = isOpen
          ? TimeRangeMinutes.formatMinutes(parsed.first.start)
          : '09:00';
      final toTime = isOpen
          ? TimeRangeMinutes.formatMinutes(parsed.last.end)
          : '18:00';

      return WorkDay(
        apiKey: key,
        dayName: dayNames[i],
        shortName: RuDates.weekdaysShort[i],
        isOpen: isOpen,
        fromTime: fromTime,
        toTime: toTime,
        intervals: parsed,
      );
    }, growable: false);
  }

  static Map<String, List<String>> toScheduleMap(List<WorkDay> days) {
    final result = <String, List<String>>{};
    for (final day in days) {
      final slots = day.toApiIntervals();
      if (slots.isNotEmpty) {
        result[day.apiKey] = slots;
      }
    }
    return result;
  }
}

@immutable
class MasterTimetable {
  const MasterTimetable({
    required this.id,
    required this.name,
    required this.workDays,
    required this.appointments,
    this.avatar,
    this.specialty,
  });

  final String id;
  final String name;
  final String? avatar;
  final String? specialty;
  final List<WorkDay> workDays;
  final List<Appointment> appointments;

  factory MasterTimetable.fromJson(
    Map<String, dynamic> json, {
    required String dayKey,
  }) {
    final id = json['id']?.toString() ?? '';
    final rawAppointments = json['appointments'];
    final appointments = rawAppointments is List
        ? rawAppointments
              .whereType<Map<Object?, Object?>>()
              .map(
                (e) => Appointment.fromTimetableJson(
                  Map<String, dynamic>.from(e),
                  fallbackEmployeeId: id,
                  fallbackDayKey: dayKey,
                ),
              )
              .toList()
        : <Appointment>[];
    appointments.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    return MasterTimetable(
      id: id,
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString(),
      specialty: json['specialty']?.toString(),
      workDays: WorkDay.listFromScheduleJson(json['schedule']),
      appointments: appointments,
    );
  }
}

@immutable
class EmployeeDetails {
  const EmployeeDetails({
    required this.id,
    required this.name,
    required this.phone,
    required this.workDays,
    required this.onlineBooking,
    required this.isActive,
    this.specialty,
    this.description,
    this.chatId,
    this.roleName,
    this.serviceIds = const [],
  });

  final String id;
  final String name;
  final String phone;
  final List<WorkDay> workDays;
  final bool onlineBooking;
  final bool isActive;
  final String? specialty;
  final String? description;
  final String? chatId;
  final String? roleName;
  final List<String> serviceIds;

  EmployeeDetails copyWith({List<WorkDay>? workDays, bool? onlineBooking}) {
    return EmployeeDetails(
      id: id,
      name: name,
      phone: phone,
      workDays: workDays ?? this.workDays,
      onlineBooking: onlineBooking ?? this.onlineBooking,
      isActive: isActive,
      specialty: specialty,
      description: description,
      chatId: chatId,
      roleName: roleName,
      serviceIds: serviceIds,
    );
  }

  factory EmployeeDetails.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role'];
    final roleName = rawRole is Map
        ? rawRole['name']?.toString()
        : rawRole?.toString();
    final rawServices = json['services'];
    final serviceIds = rawServices is List
        ? rawServices
              .whereType<Map<Object?, Object?>>()
              .map((s) => s['id']?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toList()
        : const <String>[];

    return EmployeeDetails(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      workDays: WorkDay.listFromScheduleJson(json['schedule']),
      onlineBooking: json['onlineBooking'] != false,
      isActive: json['isActive'] != false,
      specialty: json['specialty']?.toString(),
      description: json['description']?.toString(),
      chatId: json['chatId']?.toString(),
      roleName: roleName,
      serviceIds: serviceIds,
    );
  }
}

enum AnalyticsPeriod {
  week('week', '7 дней', '7 рӯз', 'Итоги за неделю', 'Ҷамъбасти ҳафта'),
  month('month', 'Месяц', 'Моҳ', 'Итоги за месяц', 'Ҷамъбасти моҳ');

  const AnalyticsPeriod(
    this.apiValue,
    this.pillLabel,
    this.pillLabelTg,
    this.sectionTitle,
    this.sectionTitleTg,
  );

  final String apiValue;
  final String pillLabel;
  final String pillLabelTg;
  final String sectionTitle;
  final String sectionTitleTg;

  String pillLabelFor(AppLanguage lang) =>
      lang.isTajik ? pillLabelTg : pillLabel;

  String sectionTitleFor(AppLanguage lang) =>
      lang.isTajik ? sectionTitleTg : sectionTitle;

  AnalyticsPeriod get toggled => this == AnalyticsPeriod.week
      ? AnalyticsPeriod.month
      : AnalyticsPeriod.week;
}

@immutable
class DailyRevenuePoint {
  const DailyRevenuePoint({
    required this.dateKey,
    required this.shortDay,
    required this.label,
    required this.revenue,
    this.records = 0,
    this.isOff = false,
    this.isFuture = false,
  });

  final String dateKey;
  final String shortDay;
  final String label;
  final int revenue;
  final int records;
  final bool isOff;
  final bool isFuture;

  String shortDayFor(AppLanguage lang, AnalyticsPeriod period) {
    if (period == AnalyticsPeriod.month) return shortDay;
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return shortDay;
    return RuDates.weekdayShort(parsed, lang: lang);
  }

  String labelFor(AppLanguage lang) {
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return label;
    return RuDates.weekdayDayMonth(parsed, lang: lang);
  }
}

@immutable
class WeeklyAnalyticsSummary {
  const WeeklyAnalyticsSummary({
    required this.totalRevenue,
    required this.points,
  });

  final int totalRevenue;
  final List<DailyRevenuePoint> points;
}
