import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Прокручиваемая полоса на 14 дней с автоцентрированием выбранного дня.
/// Повторное нажатие на уже выбранный день открывает полный календарь.
class DayStrip extends StatefulWidget {
  const DayStrip({
    super.key,
    required this.days,
    required this.selectedDayKey,
    required this.hasAppointments,
    required this.isDayOff,
    required this.onSelectDay,
    required this.onActiveDayTap,
  });

  final List<ScheduleDay> days;
  final String selectedDayKey;
  final bool Function(String dayKey) hasAppointments;
  final bool Function(DateTime date) isDayOff;
  final ValueChanged<String> onSelectDay;
  final VoidCallback onActiveDayTap;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  static const _itemSpacing = 6.0;
  static const _horizontalPadding = SabtSpace.screen;
  static const _scrollCurve = Cubic(0.23, 1, 0.32, 1);

  final ScrollController _scrollController = ScrollController();
  double _lastViewportWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant DayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keyChanged = oldWidget.selectedDayKey != widget.selectedDayKey;
    final windowChanged =
        oldWidget.days.isNotEmpty &&
        widget.days.isNotEmpty &&
        oldWidget.days.first.key != widget.days.first.key;

    if (keyChanged || windowChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected(animate: !windowChanged);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  double _cellWidthFor(double viewportWidth) {
    final available =
        viewportWidth - (_horizontalPadding * 2) - (_itemSpacing * 6);
    return (available / 7).clamp(44.0, 58.0);
  }

  void _scrollToSelected({required bool animate}) {
    if (!mounted || !_scrollController.hasClients || _lastViewportWidth <= 0) {
      return;
    }

    final idx = widget.days.indexWhere((d) => d.key == widget.selectedDayKey);
    if (idx < 0) return;

    final cellWidth = _cellWidthFor(_lastViewportWidth);
    final stride = cellWidth + _itemSpacing;
    final itemCenter = _horizontalPadding + (idx * stride) + (cellWidth / 2);
    final maxExtent = _scrollController.position.maxScrollExtent;
    final target = (itemCenter - (_lastViewportWidth / 2)).clamp(
      0.0,
      maxExtent,
    );

    if ((target - _scrollController.offset).abs() < 1.0) return;

    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (!animate || reducedMotion) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: _scrollCurve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _lastViewportWidth = constraints.maxWidth;
        final cellWidth = _cellWidthFor(constraints.maxWidth);

        return SizedBox(
          height: 80,
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              _horizontalPadding,
              SabtSpace.xs,
              _horizontalPadding,
              SabtSpace.m,
            ),
            itemCount: widget.days.length,
            separatorBuilder: (_, _) => const SizedBox(width: _itemSpacing),
            itemBuilder: (context, index) {
              final day = widget.days[index];
              final selected = day.key == widget.selectedDayKey;

              return SizedBox(
                width: cellWidth,
                child: _DayCell(
                  day: day,
                  selected: selected,
                  hasDot: widget.hasAppointments(day.key),
                  isDayOff: widget.isDayOff(day.date),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (selected) {
                      widget.onActiveDayTap();
                    } else {
                      widget.onSelectDay(day.key);
                    }
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.hasDot,
    required this.isDayOff,
    required this.onTap,
  });

  final ScheduleDay day;
  final bool selected;
  final bool hasDot;
  final bool isDayOff;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(SabtRadius.button);

    final Color bg;
    final Color border;
    final Color dowColor;
    final Color domColor;

    if (selected) {
      bg = c.primary;
      border = c.primary;
      dowColor = c.onPrimary.withValues(alpha: 0.82);
      domColor = c.onPrimary;
    } else if (day.isToday) {
      bg = c.primaryTint;
      border = c.primaryTintStrong;
      dowColor = c.onPrimaryTint;
      domColor = c.onPrimaryTint;
    } else {
      bg = Colors.transparent;
      border = Colors.transparent;
      dowColor = isDayOff ? c.textDisabled : c.textTertiary;
      domColor = isDayOff ? c.textDisabled : c.textPrimary;
    }

    final lang = context.lang;
    final l10n = context.l10n;
    final dayLabel = day.labelFor(lang);
    final semanticLabel = selected
        ? l10n.selectedDayCalendarSemantics(dayLabel)
        : dayLabel;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 64,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: radius,
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day.dowFor(lang),
                  maxLines: 1,
                  style: SabtText.microMedium.copyWith(color: dowColor),
                ),
                const SizedBox(height: 2),
                Text(
                  '${day.dom}',
                  maxLines: 1,
                  style: SabtText.dayNumber.copyWith(color: domColor),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasDot
                        ? (selected ? c.onPrimary : c.primaryText)
                        : Colors.transparent,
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
