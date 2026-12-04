/// Русское форматирование дат для расписания и календаря (без зависимости от intl).
abstract final class RuDates {
  static const weekdaysShort = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  static const weekdaysFull = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];

  static const monthsGenitive = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];

  static const monthsNominative = [
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  static const monthsShort = [
    'янв',
    'фев',
    'мар',
    'апр',
    'мая',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// `2026-12-03` — стабильный ключ дня.
  static String key(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime parseKey(String raw) {
    final fallback = dateOnly(DateTime.now());
    final parts = raw.split('-');
    if (parts.length != 3) return fallback;
    final y = int.tryParse(parts[0]) ?? fallback.year;
    final m = int.tryParse(parts[1]) ?? fallback.month;
    final d = int.tryParse(parts[2]) ?? fallback.day;
    return DateTime(y, m, d);
  }

  static String weekdayShort(DateTime d) => weekdaysShort[d.weekday - 1];

  static String weekdayFull(DateTime d) => weekdaysFull[d.weekday - 1];

  /// «3 декабря».
  static String dayMonth(DateTime d) =>
      '${d.day} ${monthsGenitive[d.month - 1]}';

  /// «3 дек».
  static String dayMonthShort(DateTime d) =>
      '${d.day} ${monthsShort[d.month - 1]}';

  /// «Чт, 3 декабря».
  static String weekdayDayMonth(DateTime d) =>
      '${weekdayShort(d)}, ${dayMonth(d)}';

  /// «Декабрь 2026».
  static String monthYear(DateTime d) =>
      '${monthsNominative[d.month - 1]} ${d.year}';

  /// Склонение существительных: `plural(5, 'запись', 'записи', 'записей')`.
  static String plural(int n, String one, String few, String many) {
    final absN = n.abs();
    final mod100 = absN % 100;
    final mod10 = absN % 10;
    if (mod100 >= 11 && mod100 <= 14) return many;
    if (mod10 == 1) return one;
    if (mod10 >= 2 && mod10 <= 4) return few;
    return many;
  }
}
