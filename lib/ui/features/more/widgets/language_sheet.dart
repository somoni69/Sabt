import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/theme/app_icons.dart';
import 'package:sabt/app/theme/sabt_dimens.dart';
import 'package:sabt/app/theme/sabt_typography.dart';
import 'package:sabt/app/theme/theme_context.dart';
import 'package:sabt/core/l10n/app_language.dart';
import 'package:sabt/core/l10n/app_strings.dart';
import 'package:sabt/core/l10n/locale_controller.dart';
import 'package:sabt/ui/kit/sabt_sheet.dart';
import 'package:sabt/ui/kit/sabt_toast.dart';

/// Шторка выбора языка приложения Sabt (Русский / Тоҷикӣ).
Future<void> showLanguageSheet(
  BuildContext context, {
  required LocaleController controller,
}) {
  return showSabtSheet<void>(
    context,
    builder: (sheetContext) => _LanguageSheet(
      controller: controller,
      onSelected: (next) {
        final changed = next != controller.language;
        unawaited(controller.setLanguage(next));
        Navigator.of(sheetContext).pop();
        if (changed && context.mounted) {
          SabtToast.show(
            context,
            AppStrings.of(next).languageChangedToast(next),
          );
        }
      },
    ),
  );
}

/// Палитра карточки языка, выведенная из точных цветов официального флага.
@immutable
class _LanguageFlagPalette {
  const _LanguageFlagPalette({
    required this.accent,
    required this.titleSelected,
    required this.selectedBg,
    required this.codeTagBg,
    required this.codeTagBorder,
  });

  /// Акцентный цвет официального флага (обводка выбранной карточки, галочка, тег кода).
  final Color accent;

  /// Усиленный контрастный тон заголовка выбранной карточки.
  final Color titleSelected;

  /// Сплошной мягкий фон выбранной карточки в тоне флага.
  final Color selectedBg;

  /// Фон компактного бейджа кода языка (`RU` / `TJ`) в активном состоянии.
  final Color codeTagBg;

  /// Обводка бейджа кода в активном состоянии.
  final Color codeTagBorder;

  /// Официальный синий флага РФ (`assets/flags/ru.png`: #0039A6).
  static const ruAccent = Color(0xFF0039A6);

  /// Официальный зелёный флага Таджикистана (`assets/flags/tj.png`: #197B30).
  static const tjAccent = Color(0xFF197B30);

  static _LanguageFlagPalette of(AppLanguage language) => switch (language) {
    AppLanguage.ru => const _LanguageFlagPalette(
      accent: ruAccent,
      titleSelected: Color(0xFF002B7F),
      selectedBg: Color(0xFFF0F5FF),
      codeTagBg: Color(0xFFDDE8FF),
      codeTagBorder: Color(0xFFBBD0FF),
    ),
    AppLanguage.tg => const _LanguageFlagPalette(
      accent: tjAccent,
      titleSelected: Color(0xFF115C23),
      selectedBg: Color(0xFFEFF8F1),
      codeTagBg: Color(0xFFDBF0E0),
      codeTagBorder: Color(0xFFB3DFBE),
    ),
  };
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.controller, required this.onSelected});

  final LocaleController controller;
  final ValueChanged<AppLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = controller.language;

    return SabtSheet(
      title: l10n.languageSheetTitle,
      showDividers: false,
      circularCloseButton: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < AppLanguage.values.length; i++) ...[
            if (i > 0) const SizedBox(height: SabtSpace.s),
            _LanguageOptionTile(
              language: AppLanguage.values[i],
              selected: AppLanguage.values[i] == current,
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(AppLanguage.values[i]);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final palette = _LanguageFlagPalette.of(language);

    return Semantics(
      button: true,
      selected: selected,
      label: '${language.nativeName}, ${language.subtitle}',
      child: Material(
        color: selected ? palette.selectedBg : c.surfaceAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SabtRadius.card),
          side: BorderSide(
            color: selected ? palette.accent : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: palette.accent.withValues(alpha: 0.08),
          highlightColor: palette.accent.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SabtSpace.m,
              vertical: 12,
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: LanguageFlagBadge(language: language)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              language.nativeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SabtText.bodyStrong.copyWith(
                                color: selected
                                    ? palette.titleSelected
                                    : c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ExcludeSemantics(
                            child: _LanguageCodeTag(
                              code: language.shortBadge,
                              selected: selected,
                              palette: palette,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        language.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.caption.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SabtSpace.s),
                if (selected)
                  Icon(AppIcons.tickCircle, size: 22, color: palette.accent)
                else
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.controlBorder, width: 1.5),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageCodeTag extends StatelessWidget {
  const _LanguageCodeTag({
    required this.code,
    required this.selected,
    required this.palette,
  });

  final String code;
  final bool selected;
  final _LanguageFlagPalette palette;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: selected ? palette.codeTagBg : c.bg,
        borderRadius: BorderRadius.circular(SabtRadius.badge),
        border: Border.all(
          color: selected ? palette.codeTagBorder : c.border,
          width: 0.8,
        ),
      ),
      child: Text(
        code,
        style: SabtText.navBadge.copyWith(
          color: selected ? palette.accent : c.textTertiary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Бейдж официального флага языка (`assets/flags/ru.png`, `assets/flags/tj.png`).
class LanguageFlagBadge extends StatelessWidget {
  const LanguageFlagBadge({
    super.key,
    required this.language,
    this.width = 48,
    this.height = 32,
  });

  final AppLanguage language;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final radius = BorderRadius.circular(SabtRadius.bar);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: c.textPrimary.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: c.textPrimary.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          language.flagAsset,
          width: width,
          height: height,
          fit: BoxFit.cover,
          cacheHeight: (height * dpr).round(),
          errorBuilder: (_, _, _) => ColoredBox(
            color: c.bg,
            child: Center(
              child: Text(
                language.shortBadge,
                style: SabtText.captionStrong.copyWith(color: c.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
