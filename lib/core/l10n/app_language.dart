import 'package:flutter/widgets.dart';

/// Поддерживаемые языки приложения Sabt.
enum AppLanguage {
  ru(
    code: 'ru',
    nativeName: 'Русский',
    subtitle: 'Русский язык',
    shortBadge: 'RU',
  ),
  tg(
    code: 'tg',
    nativeName: 'Тоҷикӣ',
    subtitle: 'Забони тоҷикӣ',
    shortBadge: 'TJ',
  );

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.subtitle,
    required this.shortBadge,
  });

  final String code;
  final String nativeName;
  final String subtitle;
  final String shortBadge;

  Locale get locale => Locale(code);

  bool get isTajik => this == AppLanguage.tg;

  static AppLanguage fromCode(String? code) =>
      code?.toLowerCase() == 'tg' ? AppLanguage.tg : AppLanguage.ru;
}
