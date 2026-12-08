import 'package:flutter/widgets.dart';
import 'package:sabt/core/l10n/app_language.dart';

/// Форматирует сумму в TJS с разделителем тысяч по пробелу (`4 070 TJS`).
String formatTjs(int amount) {
  final sign = amount < 0 ? '-' : '';
  final raw = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final posFromRight = raw.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write('\u00A0');
    }
    buffer.write(raw[i]);
  }
  return '$sign$buffer TJS';
}

/// Извлекает до 2 инициалов из имени клиента («Далер Сафаров» -> «ДС»).
String clientInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final second = parts.length > 1 ? parts[1].characters.first : '';
  return (first + second).toUpperCase();
}

/// Склонение количества рабочих дней в неделю для подзаголовка в «Ещё».
String formatWorkDaysCount(int count, {AppLanguage lang = AppLanguage.ru}) {
  if (lang.isTajik) {
    return '$count рӯзи корӣ дар ҳафта';
  }
  final mod100 = count % 100;
  final mod10 = count % 10;
  if (mod100 >= 11 && mod100 <= 14) {
    return '$count рабочих дней в неделю';
  }
  return switch (mod10) {
    1 => '$count рабочий день в неделю',
    2 || 3 || 4 => '$count рабочих дня в неделю',
    _ => '$count рабочих дней в неделю',
  };
}
