import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt_lite/app/theme/sabt_dimens.dart';
import 'package:sabt_lite/app/theme/sabt_typography.dart';
import 'package:sabt_lite/app/theme/theme_context.dart';

class SabtSegment<T> {
  const SabtSegment(this.value, this.label);

  final T value;
  final String label;
}

/// Двухпозиционный сегментированный переключатель («С именем» / «Быстрая»).
class SabtSegmented<T> extends StatelessWidget {
  const SabtSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  final List<SabtSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(SabtRadius.button),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _SegmentItem<T>(
                segment: segments[i],
                selected: segments[i].value == value,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(segments[i].value);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final SabtSegment<T> segment;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: segment.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: 40,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? c.bg : Colors.transparent,
            borderRadius: BorderRadius.circular(SabtRadius.buttonSmall),
            border: selected ? Border.all(color: c.border) : null,
          ),
          child: Text(
            segment.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                (selected ? SabtText.footnoteStrong : SabtText.footnoteMedium)
                    .copyWith(
                      color: selected ? c.textPrimary : c.textSecondary,
                    ),
          ),
        ),
      ),
    );
  }
}
