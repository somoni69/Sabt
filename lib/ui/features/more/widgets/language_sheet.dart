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

    return Semantics(
      button: true,
      selected: selected,
      label: '${language.nativeName}, ${language.subtitle}',
      child: Material(
        color: selected ? c.primaryTint : c.surfaceAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SabtRadius.card),
          side: BorderSide(
            color: selected ? c.primary : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SabtSpace.m,
              vertical: 12,
            ),
            child: Row(
              children: [
                _LanguageCodeBadge(
                  code: language.shortBadge,
                  selected: selected,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.nativeName,
                        style: SabtText.bodyStrong.copyWith(
                          color: selected ? c.primary : c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        language.subtitle,
                        style: SabtText.caption.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SabtSpace.s),
                if (selected)
                  Icon(AppIcons.tickCircle, size: 22, color: c.primary)
                else
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border, width: 1.5),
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

class _LanguageCodeBadge extends StatelessWidget {
  const _LanguageCodeBadge({required this.code, required this.selected});

  final String code;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(38 * 0.56),
      side: BorderSide(
        color: selected ? c.primary.withValues(alpha: 0.25) : c.border,
      ),
    );

    return Container(
      width: 38,
      height: 38,
      decoration: ShapeDecoration(color: c.bg, shape: shape),
      alignment: Alignment.center,
      child: Text(
        code,
        style: SabtText.footnoteStrong.copyWith(
          color: selected ? c.primary : c.textSecondary,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
