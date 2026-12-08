import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Пунктирная карточка свободного окна («09:00 · Свободно · + Записать»).
class FreeSlotCard extends StatelessWidget {
  const FreeSlotCard({
    super.key,
    required this.time,
    required this.subtitle,
    required this.onTap,
  });

  final String time;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label: l10n.freeSlotSemantics(time, subtitle),
      onTap: handleTap,
      excludeSemantics: true,
      child: SabtDashedBox(
        borderColor: c.controlBorder,
        backgroundColor: c.surface,
        child: InkWell(
          onTap: handleTap,
          borderRadius: BorderRadius.circular(SabtRadius.button),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SabtSize.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      time,
                      style: SabtText.footnoteStrong.copyWith(
                        color: c.textPrimary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SabtText.footnoteMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.slotBookCta,
                    style: SabtText.captionStrong.copyWith(
                      color: c.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
