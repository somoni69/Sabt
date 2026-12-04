import 'package:flutter/painting.dart';

/// Шкала типографики Sabt Design System 2026 на базе Golos Text.
abstract final class SabtText {
  static const fontFamily = 'Golos Text';

  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight, {
    double letterSpacing = 0,
    List<FontFeature>? fontFeatures,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    leadingDistribution: TextLeadingDistribution.even,
    fontFeatures: fontFeatures,
  );

  static const tabular = [FontFeature.tabularFigures()];

  /// 26/32 · 600 — заголовок экрана («Чт, 3 декабря», экран входа).
  static final title1 = _style(26, 32, FontWeight.w600, letterSpacing: -0.45);

  /// 28/34 · 600 tabular — сумма выручки за неделю.
  static final chartTotal = _style(
    28,
    34,
    FontWeight.w600,
    letterSpacing: -0.4,
    fontFeatures: tabular,
  );

  /// 20/26 · 600 — заголовок AppBar и bottom sheet.
  static final sheetTitle = _style(20, 26, FontWeight.w600);

  /// 19/23 · 600 tabular — число дня в полосе недели.
  static final dayNumber = _style(
    19,
    23,
    FontWeight.w600,
    fontFeatures: tabular,
  );

  /// 16.5/22 · 400 — поля ввода.
  static final input = _style(16.5, 22, FontWeight.w400);

  /// 16.5/22 · 600 — имя клиента, время записи, основная кнопка.
  static final bodyStrong = _style(16.5, 22, FontWeight.w600);

  /// 16/22 · 500 — названия строк настроек.
  static final bodyMedium = _style(16, 22, FontWeight.w500);

  /// 16/22 · 400 — базовый текст.
  static final body = _style(16, 22, FontWeight.w400);

  /// 15.5/21 · 600 — названия услуг/дней/уведомлений, цены, кнопки.
  static final calloutStrong = _style(15.5, 21, FontWeight.w600);

  /// 15/21 · 500 — числа календаря и вторичные элементы.
  static final callout = _style(15, 21, FontWeight.w500);

  /// 14.5/20 · 600 — активные чипы, нижняя навигация, малые кнопки.
  static final footnoteStrong = _style(14.5, 20, FontWeight.w600);

  /// 14/19 · 500 — подписи полей, неактивные чипы, слоты.
  static final footnoteMedium = _style(14, 19, FontWeight.w500);

  /// 14/19 · 400 — мета-подписи, название услуги в карточке, описания.
  static final footnote = _style(14, 19, FontWeight.w400);

  /// 13/17 · 600 — заголовки секций uppercase, CTA «+ Записать», быстрые отрезки времени.
  static final captionStrong = _style(13, 17, FontWeight.w600);

  /// 13/17 · 400 — подзаголовки строк, длительность, часы работы.
  static final caption = _style(13, 17, FontWeight.w400);

  /// 12/15 · 600 — бейджи статусов, счётчики, роли.
  static final micro = _style(12, 15, FontWeight.w600);

  /// 12/15 · 500 — дни недели, источник записи.
  static final microMedium = _style(12, 15, FontWeight.w500);

  /// 11/13 · 700 — бейдж счётчика в нижней навигации и на колокольчике.
  static final navBadge = _style(
    11,
    13,
    FontWeight.w700,
    fontFeatures: tabular,
  );
}
