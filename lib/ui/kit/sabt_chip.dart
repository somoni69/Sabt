import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt_lite/app/theme/sabt_dimens.dart';
import 'package:sabt_lite/app/theme/sabt_typography.dart';
import 'package:sabt_lite/app/theme/theme_context.dart';

/// Чип фильтра / выбора услуги / шаблона графика (высота 36, радиус 18).
class SabtChip extends StatelessWidget {
  const SabtChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.trailingText,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Счётчик в пилюле (для чипов фильтров на экране расписания).
  final int? count;

  /// Дополнительный текст справа (например цена услуги `80 TJS`).
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = selected ? c.primaryTint : c.surface;
    final border = selected ? c.primaryTintStrong : c.border;
    final fg = selected ? c.onPrimaryTint : c.textSecondary;
    final radius = BorderRadius.circular(SabtRadius.chip);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      selected: selected,
      label: count != null ? '$label, $count' : label,
      onTap: handleTap,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SabtSize.minTouch),
        child: Center(
          widthFactor: 1,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: border),
            ),
            child: InkWell(
              onTap: handleTap,
              borderRadius: radius,
              child: Container(
                height: SabtSize.chip,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            (selected
                                    ? SabtText.footnoteStrong
                                    : SabtText.footnoteMedium)
                                .copyWith(color: fg),
                      ),
                    ),
                    if (trailingText != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        trailingText!,
                        maxLines: 1,
                        style: SabtText.footnoteMedium.copyWith(
                          color: fg.withValues(alpha: 0.75),
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                    ],
                    if (count != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? c.primary : c.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: SabtText.micro.copyWith(
                            color: selected ? c.onPrimary : c.textSecondary,
                            fontFeatures: SabtText.tabular,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
