import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/utils/formatters.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Интерактивный мини-график реальной выручки (7 дней / месяц) из `/mobile/v2/analytics`.
class WeeklyRevenueChart extends StatelessWidget {
  const WeeklyRevenueChart({
    super.key,
    required this.points,
    required this.totalRevenue,
    required this.maxRevenue,
    required this.selectedIndex,
    required this.onSelectIndex,
    this.period = AnalyticsPeriod.week,
    this.onTogglePeriod,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  static const _trackHeight = 68.0;

  final List<DailyRevenuePoint> points;
  final int totalRevenue;
  final int maxRevenue;
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;
  final AnalyticsPeriod period;
  final VoidCallback? onTogglePeriod;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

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
            Row(
              children: [
                Container(
                  width: 120,
                  height: 26,
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const Spacer(),
                _PeriodTogglePill(
                  period: period,
                  isLoading: true,
                  reducedMotion: reducedMotion,
                  onTap: onTogglePeriod,
                ),
              ],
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
            Align(
              alignment: Alignment.centerRight,
              child: _PeriodTogglePill(
                period: period,
                isLoading: isLoading,
                reducedMotion: reducedMotion,
                onTap: onTogglePeriod,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: SabtText.footnote.copyWith(color: c.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              SabtButton(
                label: l10n.retry,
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    formatTjs(totalRevenue),
                    style: SabtText.chartTotal.copyWith(color: c.textPrimary),
                  ),
                ),
                _PeriodTogglePill(
                  period: period,
                  isLoading: isLoading,
                  reducedMotion: reducedMotion,
                  onTap: onTogglePeriod,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              period == AnalyticsPeriod.month
                  ? l10n.noRevenueMonth
                  : l10n.noRevenueWeek,
              style: SabtText.caption.copyWith(color: c.textTertiary),
            ),
          ],
        ),
      );
    }

    final safeIndex = selectedIndex.clamp(0, points.length - 1);
    final selected = points[safeIndex];
    final numberDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final switchDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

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
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: totalRevenue.toDouble()),
                        duration: numberDuration,
                        curve: const Cubic(0.23, 1, 0.32, 1),
                        builder: (context, value, _) => Text(
                          formatTjs(value.round()),
                          style: SabtText.chartTotal.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 160),
                        switchInCurve: const Cubic(0.23, 1, 0.32, 1),
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                              alignment: Alignment.centerLeft,
                              children: [...previousChildren, ?currentChild],
                            ),
                        child: Text.rich(
                          key: ValueKey(
                            '${period.name}-${selected.dateKey}-${selected.revenue}-${lang.code}',
                          ),
                          TextSpan(
                            style: SabtText.caption.copyWith(
                              color: c.textTertiary,
                            ),
                            children: [
                              TextSpan(text: '${selected.labelFor(lang)}: '),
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _PeriodTogglePill(
                  period: period,
                  isLoading: isLoading,
                  reducedMotion: reducedMotion,
                  onTap: onTogglePeriod,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 92,
              child: AnimatedSwitcher(
                duration: switchDuration,
                switchInCurve: const Cubic(0.23, 1, 0.32, 1),
                switchOutCurve: Curves.easeOut,
                child: points.length <= 7
                    ? Row(
                        key: ValueKey('row-${period.name}-${points.length}'),
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < points.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _ChartBarColumn(
                                point: points[i],
                                period: period,
                                selected: i == safeIndex,
                                fillHeight: _fillHeightFor(points[i].revenue),
                                trackHeight: _trackHeight,
                                barWidth: 24,
                                reducedMotion: reducedMotion,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelectIndex(i);
                                },
                              ),
                            ),
                          ],
                        ],
                      )
                    : _MonthBarScroller(
                        key: ValueKey('scroll-${period.name}'),
                        points: points,
                        period: period,
                        selectedIndex: safeIndex,
                        maxRevenue: maxRevenue,
                        trackHeight: _trackHeight,
                        reducedMotion: reducedMotion,
                        onSelectIndex: onSelectIndex,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _fillHeightFor(int revenue) {
    if (revenue <= 0) return 4.0;
    return _trackHeight * math.max(0.10, revenue / math.max(1, maxRevenue));
  }
}

class _MonthBarScroller extends StatefulWidget {
  const _MonthBarScroller({
    super.key,
    required this.points,
    required this.period,
    required this.selectedIndex,
    required this.maxRevenue,
    required this.trackHeight,
    required this.reducedMotion,
    required this.onSelectIndex,
  });

  final List<DailyRevenuePoint> points;
  final AnalyticsPeriod period;
  final int selectedIndex;
  final int maxRevenue;
  final double trackHeight;
  final bool reducedMotion;
  final ValueChanged<int> onSelectIndex;

  @override
  State<_MonthBarScroller> createState() => _MonthBarScrollerState();
}

class _MonthBarScrollerState extends State<_MonthBarScroller> {
  static const _columnWidth = 32.0;
  static const _columnGap = 4.0;

  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant _MonthBarScroller oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.points.length != widget.points.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected(animate: true);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollToSelected({required bool animate}) {
    if (!mounted || !_controller.hasClients) return;
    final maxScroll = _controller.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    final safeIdx = widget.selectedIndex.clamp(0, widget.points.length - 1);
    const step = _columnWidth + _columnGap;
    final viewport = _controller.position.viewportDimension;
    final target = (safeIdx * step - (viewport - _columnWidth) / 2).clamp(
      0.0,
      maxScroll,
    );

    if (animate && !widget.reducedMotion) {
      _controller.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: const Cubic(0.23, 1, 0.32, 1),
      );
    } else {
      _controller.jumpTo(target);
    }
  }

  double _fillHeightFor(int revenue) {
    if (revenue <= 0) return 4.0;
    return widget.trackHeight *
        math.max(0.10, revenue / math.max(1, widget.maxRevenue));
  }

  @override
  Widget build(BuildContext context) {
    // Столбцов не больше 31, поэтому строим их все сразу, а не лениво:
    // в ленивом списке каждый столбец, попадая на экран при прокрутке,
    // создавался заново и снова запускал анимацию роста — отсюда рывки.
    // RepaintBoundary превращает прокрутку в простой сдвиг готового слоя.
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: RepaintBoundary(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < widget.points.length; i++) ...[
              if (i > 0) const SizedBox(width: _columnGap),
              SizedBox(
                width: _columnWidth,
                child: _ChartBarColumn(
                  point: widget.points[i],
                  period: widget.period,
                  selected: i == widget.selectedIndex,
                  fillHeight: _fillHeightFor(widget.points[i].revenue),
                  trackHeight: widget.trackHeight,
                  barWidth: 20,
                  reducedMotion: widget.reducedMotion,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onSelectIndex(i);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PeriodTogglePill extends StatelessWidget {
  const _PeriodTogglePill({
    required this.period,
    required this.isLoading,
    required this.reducedMotion,
    this.onTap,
  });

  final AnalyticsPeriod period;
  final bool isLoading;
  final bool reducedMotion;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final pillLabel = period.pillLabelFor(lang);
    final radius = BorderRadius.circular(SabtRadius.bar);
    final duration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap?.call();
    }

    return Semantics(
      button: onTap != null,
      label: l10n.periodToggleSemantics(pillLabel),
      onTap: onTap != null ? handleTap : null,
      excludeSemantics: true,
      child: Material(
        color: c.primaryTint,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.primaryTintStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap != null ? handleTap : null,
          borderRadius: radius,
          child: AnimatedSize(
            duration: duration,
            curve: const Cubic(0.23, 1, 0.32, 1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: const Cubic(0.23, 1, 0.32, 1),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.92, end: 1).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      pillLabel,
                      key: ValueKey('${period.name}-${lang.code}'),
                      style: SabtText.micro.copyWith(color: c.onPrimaryTint),
                    ),
                  ),
                  if (isLoading) ...[
                    const SizedBox(width: 6),
                    SizedBox.square(
                      dimension: 10,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: c.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartBarColumn extends StatelessWidget {
  const _ChartBarColumn({
    required this.point,
    required this.period,
    required this.selected,
    required this.fillHeight,
    required this.trackHeight,
    required this.barWidth,
    required this.reducedMotion,
    required this.onTap,
  });

  final DailyRevenuePoint point;
  final AnalyticsPeriod period;
  final bool selected;
  final double fillHeight;
  final double trackHeight;
  final double barWidth;
  final bool reducedMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final barDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return Semantics(
      button: true,
      selected: selected,
      label: '${point.labelFor(lang)}: ${formatTjs(point.revenue)}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              width: barWidth,
              height: trackHeight,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: c.chartTrack,
                borderRadius: BorderRadius.circular(SabtRadius.bar),
              ),
              clipBehavior: Clip.antiAlias,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 4.0, end: fillHeight),
                duration: barDuration,
                curve: const Cubic(0.23, 1, 0.32, 1),
                builder: (context, animatedHeight, _) => AnimatedContainer(
                  duration: reducedMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: const Cubic(0.23, 1, 0.32, 1),
                  width: double.infinity,
                  height: animatedHeight,
                  decoration: BoxDecoration(
                    color: selected ? c.chartBarSelected : c.chartBar,
                    borderRadius: BorderRadius.circular(SabtRadius.bar),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              point.shortDayFor(lang, period),
              maxLines: 1,
              style: (selected ? SabtText.micro : SabtText.microMedium)
                  .copyWith(
                    color: selected ? c.primaryText : c.textTertiary,
                    fontFeatures: SabtText.tabular,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
