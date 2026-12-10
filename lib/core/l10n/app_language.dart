import 'package:flutter/widgets.dart';

/// Поддерживаемые языки приложения Sabt.
enum AppLanguage {
  ru(
    code: 'ru',
    nativeName: 'Русский',
    subtitle: 'Русский язык',
    shortBadge: 'RU',
    flagAsset: 'assets/flags/ru.png',
  ),
  tg(
    code: 'tg',
    nativeName: 'Тоҷикӣ',
    subtitle: 'Забони тоҷикӣ',
    shortBadge: 'TJ',
    flagAsset: 'assets/flags/tj.png',
  );

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.subtitle,
    required this.shortBadge,
    required this.flagAsset,
  });

  final String code;
  final String nativeName;
  final String subtitle;
  final String shortBadge;
  final String flagAsset;

  Locale get locale => Locale(code);

  bool get isTajik => this == AppLanguage.tg;

  static AppLanguage fromCode(String? code) =>
      code?.toLowerCase() == 'tg' ? AppLanguage.tg : AppLanguage.ru;
}
