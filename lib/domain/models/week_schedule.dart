import 'package:flutter/foundation.dart';
import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/domain/models/studio_models.dart';

/// Готовые варианты графика (полностью совпадают с `app_business`):
/// в каждом варианте обеденный перерыв 12:00–13:00 включён сразу.
enum SchedulePreset {
  daily('Каждый день', 'Ҳар рӯз', 7, 9 * 60, 20 * 60),
  monSat('Пн–Сб', 'Дш–Шб', 6, 9 * 60, 19 * 60),
  monFri('Пн–Пт', 'Дш–Ҷм', 5, 9 * 60, 18 * 60);

  const SchedulePreset(
    this.title,
    this.titleTg,
    this.dayCount,
    this.from,
    this.to,
  );

  final String title;
  final String titleTg;
  final int dayCount;
  final int from;
  final int to;

  String titleFor(AppLanguage lang) => lang.isTajik ? titleTg : title;

  Set<int> get days => {for (var d = 0; d < dayCount; d++) d};

  String get hours =>
      '${TimeRangeMinutes.formatMinutes(from)}–${TimeRangeMinutes.formatMinutes(to)}';
}

/// График одного рабочего дня: рабочие часы (`workStart–workEnd`) и опциональный
/// перерыв (`breakStart–breakEnd`) строго внутри смены.
///
/// В API `employees.schedule` конвертируется точно как в `app_business`:
/// - без перерыва: `["09:00-18:00"]`
/// - с перерывом 12:00–13:00: `["09:00-12:00", "13:00-18:00"]`
@immutable
class DaySchedule {
  const DaySchedule({
    required this.workStart,
    required this.workEnd,
    this.breakStart,
    this.breakEnd,
  });

  static const int step = 30;
  static const int defaultBreakStart = 12 * 60;
  static const int defaultBreakEnd = 13 * 60;
  static const int latest = 24 * 60 - step; // 23:30

  /// Стандартная смена при включении нового рабочего дня.
  static const standard = DaySchedule(workStart: '09:00', workEnd: '18:00');

  final String workStart;
  final String workEnd;
  final String? breakStart;
  final String? breakEnd;

  bool get hasBreak => breakStart != null && breakEnd != null;

  /// «09:00–18:00».
  String get hours => '$workStart–$workEnd';

  int get startMinutes => minutesOf(workStart) ?? 9 * 60;
  int get endMinutes => minutesOf(workEnd) ?? 18 * 60;
  int? get breakStartMinutes =>
      breakStart == null ? null : minutesOf(breakStart!);
  int? get breakEndMinutes => breakEnd == null ? null : minutesOf(breakEnd!);

  /// Подпись перерыва: текущий или тот, что включится по умолчанию.
  String get breakLabel {
    if (hasBreak) return '$breakStart–$breakEnd';
    final fallback = withDefaultBreak();
    if (fallback != null) return '${fallback.breakStart}–${fallback.breakEnd}';
    return '${TimeRangeMinutes.formatMinutes(defaultBreakStart)}–'
        '${TimeRangeMinutes.formatMinutes(defaultBreakEnd)}';
  }

  /// Перерыв должен лежать строго внутри рабочих часов.
  bool get isBreakValid {
    if (!hasBreak) return true;
    final ws = minutesOf(workStart);
    final we = minutesOf(workEnd);
    final bs = minutesOf(breakStart!);
    final be = minutesOf(breakEnd!);
    if (ws == null || we == null || bs == null || be == null) return false;
    return bs > ws && be < we && bs < be;
  }

  DaySchedule copyWith({
    String? workStart,
    String? workEnd,
    String? breakStart,
    String? breakEnd,
    bool clearBreak = false,
  }) {
    return DaySchedule(
      workStart: workStart ?? this.workStart,
      workEnd: workEnd ?? this.workEnd,
      breakStart: clearBreak ? null : (breakStart ?? this.breakStart),
      breakEnd: clearBreak ? null : (breakEnd ?? this.breakEnd),
    );
  }

  /// Задаёт начало смены в минутах, автоматически сдвигая конец при необходимости
  /// и убирая перерыв, если он вышел за новые границы смены.
  DaySchedule withStartMinutes(int minutes) {
    final nextStart = minutes.clamp(0, latest - step);
    final nextEnd = endMinutes <= nextStart
        ? (nextStart + step).clamp(step, latest)
        : endMinutes;
    return _withBounds(nextStart, nextEnd);
  }

  /// Задаёт конец смены в минутах.
  DaySchedule withEndMinutes(int minutes) {
    final nextEnd = minutes.clamp(step, latest);
    final nextStart = startMinutes >= nextEnd
        ? (nextEnd - step).clamp(0, latest - step)
        : startMinutes;
    return _withBounds(nextStart, nextEnd);
  }

  DaySchedule shiftStart(int delta) => withStartMinutes(startMinutes + delta);
  DaySchedule shiftEnd(int delta) => withEndMinutes(endMinutes + delta);

  DaySchedule _withBounds(int nextStart, int nextEnd) {
    final updated = copyWith(
      workStart: TimeRangeMinutes.formatMinutes(nextStart),
      workEnd: TimeRangeMinutes.formatMinutes(nextEnd),
    );
    return updated.isBreakValid ? updated : updated.copyWith(clearBreak: true);
  }

  /// Минимально и максимально допустимые минуты начала перерыва внутри смены.
  bool get canShiftBreakStartEarlier =>
      hasBreak && breakStartMinutes! - step > startMinutes;
  bool get canShiftBreakStartLater =>
      hasBreak && breakStartMinutes! + step < breakEndMinutes!;
  bool get canShiftBreakEndEarlier =>
      hasBreak && breakEndMinutes! - step > breakStartMinutes!;
  bool get canShiftBreakEndLater =>
      hasBreak && breakEndMinutes! + step < endMinutes;

  /// Задаёт начало перерыва строго внутри `(workStart, workEnd)`.
  DaySchedule withBreakStartMinutes(int minutes) {
    if (!hasBreak) return this;
    final ws = startMinutes;
    final we = endMinutes;
    final minStart = ws + 15;
    final maxStart = we - 30;
    if (minStart > maxStart) return this;
    final nextBs = minutes.clamp(minStart, maxStart);
    var nextBe = breakEndMinutes!;
    if (nextBe <= nextBs) {
      nextBe = (nextBs + step).clamp(nextBs + 15, we - 15);
    }
    if (nextBs > ws && nextBe < we && nextBs < nextBe) {
      return copyWith(
        breakStart: TimeRangeMinutes.formatMinutes(nextBs),
        breakEnd: TimeRangeMinutes.formatMinutes(nextBe),
      );
    }
    return this;
  }

  /// Задаёт конец перерыва строго внутри `(workStart, workEnd)`.
  DaySchedule withBreakEndMinutes(int minutes) {
    if (!hasBreak) return this;
    final ws = startMinutes;
    final we = endMinutes;
    final minEnd = ws + 30;
    final maxEnd = we - 15;
    if (minEnd > maxEnd) return this;
    final nextBe = minutes.clamp(minEnd, maxEnd);
    var nextBs = breakStartMinutes!;
    if (nextBs >= nextBe) {
      nextBs = (nextBe - step).clamp(ws + 15, nextBe - 15);
    }
    if (nextBs > ws && nextBe < we && nextBs < nextBe) {
      return copyWith(
        breakStart: TimeRangeMinutes.formatMinutes(nextBs),
        breakEnd: TimeRangeMinutes.formatMinutes(nextBe),
      );
    }
    return this;
  }

  DaySchedule shiftBreakStart(int delta) =>
      hasBreak ? withBreakStartMinutes(breakStartMinutes! + delta) : this;

  DaySchedule shiftBreakEnd(int delta) =>
      hasBreak ? withBreakEndMinutes(breakEndMinutes! + delta) : this;

  /// Переключает перерыв: выключает или подбирает по умолчанию (`12:00–13:00`
  /// либо середину смены). Возвращает `null`, если смена слишком короткая.
  DaySchedule? toggleBreak() {
    if (hasBreak) return copyWith(clearBreak: true);
    return withDefaultBreak();
  }

  /// Перерыв по умолчанию: 12:00–13:00; если не попадает в смену — час
  /// в середине смены, для короткой смены — полчаса. `null` — не помещается.
  DaySchedule? withDefaultBreak() {
    final ws = minutesOf(workStart);
    final we = minutesOf(workEnd);
    if (ws == null || we == null) return null;

    DaySchedule? fit(int start, int end) => start > ws && end < we
        ? copyWith(
            breakStart: TimeRangeMinutes.formatMinutes(start),
            breakEnd: TimeRangeMinutes.formatMinutes(end),
          )
        : null;

    final middle = (ws + we) ~/ 2 ~/ step * step;
    return fit(defaultBreakStart, defaultBreakEnd) ??
        fit(middle - step, middle + step) ??
        fit(middle, middle + step);
  }

  /// Разбирает интервалы дня из `WorkDay` / API:
  /// `["09:00-12:00", "13:00-18:00"]` → работа 09:00–18:00, перерыв 12:00–13:00.
  static DaySchedule? fromIntervals(List<TimeRangeMinutes> intervals) {
    if (intervals.isEmpty) return null;
    final sorted = List<TimeRangeMinutes>.from(intervals)
      ..sort((a, b) => a.start.compareTo(b.start));
    if (sorted.length == 1) {
      return DaySchedule(
        workStart: TimeRangeMinutes.formatMinutes(sorted.first.start),
        workEnd: TimeRangeMinutes.formatMinutes(sorted.first.end),
      );
    }
    return DaySchedule(
      workStart: TimeRangeMinutes.formatMinutes(sorted.first.start),
      workEnd: TimeRangeMinutes.formatMinutes(sorted.last.end),
      breakStart: TimeRangeMinutes.formatMinutes(sorted.first.end),
      breakEnd: TimeRangeMinutes.formatMinutes(sorted[1].start),
    );
  }

  /// Интервалы рабочего дня для API / `WorkDay`.
  List<TimeRangeMinutes> toIntervals() {
    final ws = startMinutes;
    final we = endMinutes;
    if (we <= ws) return const [];
    final whole = [TimeRangeMinutes(ws, we)];
    if (!hasBreak) return whole;

    final bs = breakStartMinutes;
    final be = breakEndMinutes;
    if (bs == null || be == null || be <= ws || bs >= we || bs >= be) {
      return whole;
    }

    final ranges = [
      if (bs > ws) TimeRangeMinutes(ws, bs),
      if (be < we) TimeRangeMinutes(be, we),
    ];
    return ranges.isEmpty ? whole : ranges;
  }

  static int? minutesOf(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return hour * 60 + minute;
  }

  @override
  bool operator ==(Object other) =>
      other is DaySchedule &&
      other.workStart == workStart &&
      other.workEnd == workEnd &&
      other.breakStart == breakStart &&
      other.breakEnd == breakEnd;

  @override
  int get hashCode => Object.hash(workStart, workEnd, breakStart, breakEnd);
}

/// Состояние редактора графика (повторяет `EmployeeScheduleState` из `app_business`):
/// пресеты сверху, рабочие дни Пн–Вс, единый режим часов/перерыва или «Разные часы по дням».
@immutable
class WeekScheduleEditorState {
  const WeekScheduleEditorState({
    required this.week,
    required this.perDay,
    required this.preset,
    required this.commonDay,
  });

  /// 7 дней недели (`monday` … `sunday`); `null` — выходной.
  final Map<String, DaySchedule?> week;
  final bool perDay;
  final SchedulePreset? preset;
  final DaySchedule commonDay;

  factory WeekScheduleEditorState.fromWorkDays(List<WorkDay> workDays) {
    final week = <String, DaySchedule?>{};
    final workingIndices = <int>[];
    final workingDays = <DaySchedule>[];

    for (var i = 0; i < WorkDay.apiKeys.length; i++) {
      final key = WorkDay.apiKeys[i];
      WorkDay? matchedDay;
      for (final item in workDays) {
        if (item.apiKey == key) {
          matchedDay = item;
          break;
        }
      }
      final day = matchedDay != null && matchedDay.isOpen
          ? DaySchedule.fromIntervals(
              matchedDay.intervals.isNotEmpty
                  ? matchedDay.intervals
                  : [
                      ?TimeRangeMinutes.tryParse(
                        '${matchedDay.fromTime}-${matchedDay.toTime}',
                      ),
                    ],
            )
          : null;
      week[key] = day;
      if (day != null) {
        workingIndices.add(i);
        workingDays.add(day);
      }
    }

    if (workingDays.isEmpty) {
      return WeekScheduleEditorState(
        week: week,
        perDay: false,
        preset: null,
        commonDay: DaySchedule.standard,
      );
    }

    final first = workingDays.first;
    final cleanFirst = first.isBreakValid
        ? first
        : first.copyWith(clearBreak: true);
    final allSame = workingDays.every((d) => d == first);

    if (!allSame) {
      return WeekScheduleEditorState(
        week: week,
        perDay: true,
        preset: null,
        commonDay: cleanFirst,
      );
    }

    final workingSet = workingIndices.toSet();
    SchedulePreset? matchedPreset;
    for (final p in SchedulePreset.values) {
      if (setEquals(p.days, workingSet) &&
          cleanFirst.startMinutes == p.from &&
          cleanFirst.endMinutes == p.to &&
          cleanFirst.hasBreak &&
          cleanFirst.breakStartMinutes == DaySchedule.defaultBreakStart &&
          cleanFirst.breakEndMinutes == DaySchedule.defaultBreakEnd) {
        matchedPreset = p;
        break;
      }
    }

    return WeekScheduleEditorState(
      week: week,
      perDay: false,
      preset: matchedPreset,
      commonDay: cleanFirst,
    );
  }

  Set<int> get selectedDays => {
    for (var d = 0; d < WorkDay.apiKeys.length; d++)
      if (week[WorkDay.apiKeys[d]] != null) d,
  };

  bool get hasWorkingDays => week.values.any((d) => d != null);

  /// Подпись справа от «Свой график», когда он выбран.
  String? get customHoursLabel => customHoursLabelFor(AppLanguage.ru);

  String? customHoursLabelFor(AppLanguage lang) {
    if (preset != null) return null;
    if (!perDay) return commonDay.hours;
    final hours = {
      for (final day in week.values)
        if (day != null) day.hours,
    };
    if (hours.isEmpty) return null;
    return hours.length == 1
        ? hours.single
        : (lang.isTajik ? 'аз рӯи рӯзҳо' : 'по дням');
  }

  /// Краткая сводка графика одной строкой: «Пн–Сб, 09:00–19:00» и т. п.
  String get summaryLabel => summaryLabelFor(AppLanguage.ru);

  String summaryLabelFor(AppLanguage lang) {
    final working = <int>[];
    final hours = <String>{};
    for (var d = 0; d < WorkDay.apiKeys.length; d++) {
      final item = week[WorkDay.apiKeys[d]];
      if (item == null) continue;
      working.add(d);
      hours.add(item.hours);
    }
    if (working.isEmpty) {
      return lang.isTajik ? 'Тамоми ҳафта истироҳат' : 'Выходные на всю неделю';
    }

    final labels = RuDates.weekdaysShortFor(lang);
    final String daysText;
    if (working.length == 7) {
      daysText = lang.isTajik ? 'Ҳар рӯз' : 'Каждый день';
    } else if (working.length > 2 &&
        working.last - working.first + 1 == working.length) {
      daysText = '${labels[working.first]}–${labels[working.last]}';
    } else {
      daysText = working.map((d) => labels[d]).join(', ');
    }
    final hoursText = hours.length == 1
        ? hours.single
        : (lang.isTajik
              ? 'соатҳо дар рӯзҳо гуногунанд'
              : 'часы по дням разные');
    return '$daysText, $hoursText';
  }

  WeekScheduleEditorState choosePreset(SchedulePreset p) {
    final day = DaySchedule(
      workStart: TimeRangeMinutes.formatMinutes(p.from),
      workEnd: TimeRangeMinutes.formatMinutes(p.to),
      breakStart: TimeRangeMinutes.formatMinutes(DaySchedule.defaultBreakStart),
      breakEnd: TimeRangeMinutes.formatMinutes(DaySchedule.defaultBreakEnd),
    );
    return WeekScheduleEditorState(
      week: {
        for (var d = 0; d < WorkDay.apiKeys.length; d++)
          WorkDay.apiKeys[d]: p.days.contains(d) ? day : null,
      },
      perDay: false,
      preset: p,
      commonDay: day,
    );
  }

  WeekScheduleEditorState chooseCustom() => WeekScheduleEditorState(
    week: week,
    perDay: perDay,
    preset: null,
    commonDay: commonDay,
  );

  WeekScheduleEditorState toggleDay(int dayIndex) {
    final key = WorkDay.apiKeys[dayIndex];
    final next = {...week};
    if (next[key] != null) {
      next[key] = null;
    } else {
      next[key] = perDay ? (_firstWorkingDay() ?? commonDay) : commonDay;
    }
    return WeekScheduleEditorState(
      week: next,
      perDay: perDay,
      preset: null,
      commonDay: commonDay,
    );
  }

  WeekScheduleEditorState setPerDay(bool enabled) {
    if (enabled == perDay) return this;
    if (enabled) {
      return WeekScheduleEditorState(
        week: week,
        perDay: true,
        preset: null,
        commonDay: _firstWorkingDay() ?? commonDay,
      );
    }
    final template = _firstWorkingDay() ?? commonDay;
    return WeekScheduleEditorState(
      week: {
        for (final entry in week.entries)
          entry.key: entry.value == null ? null : template,
      },
      perDay: false,
      preset: null,
      commonDay: template,
    );
  }

  WeekScheduleEditorState updateCommon(DaySchedule nextCommon) =>
      WeekScheduleEditorState(
        week: {
          for (final entry in week.entries)
            entry.key: entry.value == null ? null : nextCommon,
        },
        perDay: false,
        preset: null,
        commonDay: nextCommon,
      );

  WeekScheduleEditorState updateDay(String dayKey, DaySchedule nextDay) {
    final next = {...week, dayKey: nextDay};
    return WeekScheduleEditorState(
      week: next,
      perDay: true,
      preset: null,
      commonDay: _firstWorkingDay(next) ?? commonDay,
    );
  }

  WeekScheduleEditorState clearAll() => WeekScheduleEditorState(
    week: {for (final key in WorkDay.apiKeys) key: null},
    perDay: false,
    preset: null,
    commonDay: commonDay,
  );

  DaySchedule? _firstWorkingDay([Map<String, DaySchedule?>? source]) {
    final map = source ?? week;
    for (final key in WorkDay.apiKeys) {
      final item = map[key];
      if (item != null) return item;
    }
    return null;
  }

  /// Конвертирует состояние редактора в список `WorkDay` для сохранения в БД Sabt.
  List<WorkDay> toWorkDays() {
    return List<WorkDay>.generate(WorkDay.apiKeys.length, (i) {
      final key = WorkDay.apiKeys[i];
      final day = week[key];
      if (day == null) {
        return WorkDay(
          apiKey: key,
          dayName: WorkDay.dayNames[i],
          shortName: RuDates.weekdaysShort[i],
          isOpen: false,
          fromTime: '09:00',
          toTime: '18:00',
        );
      }
      final intervals = day.toIntervals();
      return WorkDay(
        apiKey: key,
        dayName: WorkDay.dayNames[i],
        shortName: RuDates.weekdaysShort[i],
        isOpen: intervals.isNotEmpty,
        fromTime: day.workStart,
        toTime: day.workEnd,
        intervals: intervals,
      );
    }, growable: false);
  }
}
