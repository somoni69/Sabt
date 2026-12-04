import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/utils/formatters.dart';
import 'package:sabt_lite/domain/models/studio_models.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Интерактивный мини-график реальной выручки за 7 дней из `/mobile/v2/analytics`.
class WeeklyRevenueChart extends StatelessWidget {
  const WeeklyRevenueChart({
    super.key,
    required this.points,
    required this.totalRevenue,
    required this.maxRevenue,
    required this.selectedIndex,
    required this.onSelectIndex,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  final List<DailyRevenuePoint> points;
  final int totalRevenue;
  final int maxRevenue;
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  static const _trackHeight = 68.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (isLoading && points.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(SabtSpace.l),
        decoration: BoxDecoration(
          color: c.groupedCell,
          borderRadius: BorderRadius.circular(SabtRadius.grouped),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 120,
              height: 26,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: 150,
              height: 14,
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 92,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 24,
                          height: _trackHeight,
                          decoration: BoxDecoration(
                            color: c.chartTrack,
                            borderRadius: BorderRadius.circular(SabtRadius.bar),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null && points.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(SabtSpace.l),
        decoration: BoxDecoration(
          color: c.groupedCell,
          borderRadius: BorderRadius.circular(SabtRadius.grouped),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: SabtText.footnote.copyWith(color: c.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              SabtButton(
                label: 'Повторить',
                variant: SabtButtonVariant.tint,
                size: SabtButtonSize.small,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      );
    }

    if (points.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(SabtSpace.l),
        decoration: BoxDecoration(
          color: c.groupedCell,
          borderRadius: BorderRadius.circular(SabtRadius.grouped),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formatTjs(totalRevenue),
              style: SabtText.chartTotal.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Нет данных по выручке за текущую неделю',
              style: SabtText.caption.copyWith(color: c.textTertiary),
            ),
          ],
        ),
      );
    }

    final safeIndex = selectedIndex.clamp(0, points.length - 1);
    final selected = points[safeIndex];

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(SabtSpace.l),
        decoration: BoxDecoration(
          color: c.groupedCell,
          borderRadius: BorderRadius.circular(SabtRadius.grouped),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatTjs(totalRevenue),
                        style: SabtText.chartTotal.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          style: SabtText.caption.copyWith(
                            color: c.textTertiary,
                          ),
                          children: [
                            TextSpan(text: '${selected.label}: '),
                            TextSpan(
                              text: formatTjs(selected.revenue),
                              style: SabtText.captionStrong.copyWith(
                                color: c.textPrimary,
                                fontFeatures: SabtText.tabular,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: c.primaryTint,
                    borderRadius: BorderRadius.circular(SabtRadius.badge),
                  ),
                  child: Text(
                    '7 дней',
                    style: SabtText.micro.copyWith(color: c.onPrimaryTint),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 92,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < points.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _ChartBarColumn(
                        point: points[i],
                        selected: i == safeIndex,
                        fillHeight: points[i].revenue <= 0
                            ? 4.0
                            : _trackHeight *
                                  math.max(
                                    0.10,
                                    points[i].revenue / math.max(1, maxRevenue),
                                  ),
                        trackHeight: _trackHeight,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelectIndex(i);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartBarColumn extends StatelessWidget {
  const _ChartBarColumn({
    required this.point,
    required this.selected,
    required this.fillHeight,
    required this.trackHeight,
    required this.onTap,
  });

  final DailyRevenuePoint point;
  final bool selected;
  final double fillHeight;
  final double trackHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      label: '${point.label}: ${formatTjs(point.revenue)}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: 24,
              height: trackHeight,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: c.chartTrack,
                borderRadius: BorderRadius.circular(SabtRadius.bar),
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                height: fillHeight,
                decoration: BoxDecoration(
                  color: selected ? c.chartBarSelected : c.chartBar,
                  borderRadius: BorderRadius.circular(SabtRadius.bar),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              point.shortDay,
              maxLines: 1,
              style: (selected ? SabtText.micro : SabtText.microMedium)
                  .copyWith(color: selected ? c.primaryText : c.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
