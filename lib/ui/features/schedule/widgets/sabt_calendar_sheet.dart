import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Открывает чистый анимированный календарь Sabt без лишних рамок для выбора любой даты.
Future<DateTime?> showSabtCalendarSheet(
  BuildContext context, {
  required StudioViewModel viewModel,
}) {
  return showSabtSheet<DateTime>(
    context,
    builder: (_) => _SabtCalendarSheetBody(viewModel: viewModel),
  );
}

class _SabtCalendarSheetBody extends StatefulWidget {
  const _SabtCalendarSheetBody({required this.viewModel});

  final StudioViewModel viewModel;

  @override
  State<_SabtCalendarSheetBody> createState() => _SabtCalendarSheetBodyState();
}

class _SabtCalendarSheetBodyState extends State<_SabtCalendarSheetBody> {
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);
  static const _calendarGridHeight = 6 * 44.0 + 5 * 6.0;

  late DateTime _pickedDate;
  late DateTime _visibleMonth;
  final Set<int> _loadedMonths = <int>{};

  /// Направление анимации смены месяца: `+1` (вперёд), `-1` (назад).
  int _monthDirection = 1;
  bool _pickingMonthYear = false;

  @override
  void initState() {
    super.initState();
    _pickedDate = RuDates.dateOnly(widget.viewModel.selectedDate);
    _visibleMonth = DateTime(_pickedDate.year, _pickedDate.month);
    _loadMonthCountsIfNeeded(_visibleMonth);
  }

  void _loadMonthCountsIfNeeded(DateTime month) {
    final key = month.year * 12 + month.month;
    if (!_loadedMonths.add(key)) return;
    final firstDay = DateTime(month.year, month.month);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    unawaited(widget.viewModel.loadCountsForRange(from: firstDay, to: lastDay));
  }

  void _shiftMonth(int delta) {
    if (delta == 0) return;
    HapticFeedback.selectionClick();
    final target = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    setState(() {
      _monthDirection = delta > 0 ? 1 : -1;
      _visibleMonth = target;
    });
    _loadMonthCountsIfNeeded(target);
  }

  void _onPagerMonthChanged(DateTime month) {
    final nextIdx = month.year * 12 + month.month;
    final currentIdx = _visibleMonth.year * 12 + _visibleMonth.month;
    if (nextIdx == currentIdx) return;
    HapticFeedback.selectionClick();
    setState(() {
      _monthDirection = nextIdx > currentIdx ? 1 : -1;
      _visibleMonth = month;
    });
    _loadMonthCountsIfNeeded(month);
  }

  void _shiftYear(int delta) {
    if (delta == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _monthDirection = delta > 0 ? 1 : -1;
      _visibleMonth = DateTime(_visibleMonth.year + delta, _visibleMonth.month);
    });
  }

  void _pickMonthFromGrid(int month) {
    HapticFeedback.selectionClick();
    final target = DateTime(_visibleMonth.year, month);
    setState(() {
      _monthDirection = target.isAfter(_visibleMonth) ? 1 : -1;
      _visibleMonth = target;
      _pickingMonthYear = false;
    });
    _loadMonthCountsIfNeeded(target);
  }

  void _selectDate(DateTime date) {
    final normalized = RuDates.dateOnly(date);
    final targetMonth = DateTime(normalized.year, normalized.month);
    final currentMonthIndex = _visibleMonth.year * 12 + _visibleMonth.month;
    final targetMonthIndex = targetMonth.year * 12 + targetMonth.month;

    HapticFeedback.selectionClick();
    final monthChanged = targetMonthIndex != currentMonthIndex;
    setState(() {
      if (monthChanged) {
        _monthDirection = targetMonthIndex > currentMonthIndex ? 1 : -1;
        _visibleMonth = targetMonth;
      }
      _pickedDate = normalized;
      _pickingMonthYear = false;
    });
    if (monthChanged) _loadMonthCountsIfNeeded(targetMonth);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final vm = widget.viewModel;
    final today = vm.todayDate;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final weekdaysSingle = RuDates.weekdaysSingleFor(lang);

    final quickOptions = [
      (l10n.yesterday, today.subtract(const Duration(days: 1))),
      (l10n.today, today),
      (l10n.tomorrow, today.add(const Duration(days: 1))),
    ];

    final titleKey = ValueKey(
      '${_pickingMonthYear}_${_visibleMonth.year}_${_visibleMonth.month}',
    );

    return SabtSheet(
      title: l10n.pickDateTitle,
      showDividers: false,
      circularCloseButton: true,
      footer: SabtButton(
        label: l10n.showDateButton(
          RuDates.weekdayDayMonth(_pickedDate, lang: lang),
        ),
        expand: true,
        onPressed: () => Navigator.of(context).pop(_pickedDate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < quickOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _QuickDatePill(
                    label: quickOptions[i].$1,
                    selected: RuDates.isSameDay(
                      quickOptions[i].$2,
                      _pickedDate,
                    ),
                    onTap: () => _selectDate(quickOptions[i].$2),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: SabtSpace.l),
          Row(
            children: [
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _pickingMonthYear = !_pickingMonthYear);
                },
                borderRadius: BorderRadius.circular(SabtRadius.badge),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRect(
                        child: AnimatedSwitcher(
                          duration: switchDuration,
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                                alignment: Alignment.centerLeft,
                                children: [...previousChildren, ?currentChild],
                              ),
                          transitionBuilder: (child, animation) {
                            final isIncoming = child.key == titleKey;
                            if (!isIncoming) {
                              return FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: animation,
                                  curve: const Interval(
                                    0.55,
                                    1.0,
                                    curve: Curves.easeOut,
                                  ),
                                ),
                                child: child,
                              );
                            }
                            final curvedIn = CurvedAnimation(
                              parent: animation,
                              curve: const Interval(0.4, 1.0, curve: _easeOut),
                            );
                            return FadeTransition(
                              opacity: curvedIn,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: Offset(0.08 * _monthDirection, 0),
                                  end: Offset.zero,
                                ).animate(curvedIn),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            _pickingMonthYear
                                ? '${_visibleMonth.year} ${l10n.yearShortSuffix}'
                                : RuDates.monthYear(_visibleMonth, lang: lang),
                            key: titleKey,
                            style: SabtText.calloutStrong.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _pickingMonthYear ? 0.5 : 0.0,
                        duration: switchDuration,
                        curve: _easeOut,
                        child: Icon(
                          AppIcons.chevronDown,
                          size: 16,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              _PlainArrowButton(
                tooltip: _pickingMonthYear ? l10n.prevYear : l10n.prevMonth,
                icon: AppIcons.chevronLeft,
                onPressed: () =>
                    _pickingMonthYear ? _shiftYear(-1) : _shiftMonth(-1),
              ),
              const SizedBox(width: 4),
              _PlainArrowButton(
                tooltip: _pickingMonthYear ? l10n.nextYear : l10n.nextMonth,
                icon: AppIcons.chevronRight,
                onPressed: () =>
                    _pickingMonthYear ? _shiftYear(1) : _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: SabtSpace.m),
          AnimatedSwitcher(
            duration: switchDuration,
            switchInCurve: _easeOut,
            switchOutCurve: Curves.easeOut,
            child: _pickingMonthYear
                ? _MonthPickerGrid(
                    key: ValueKey('months_${_visibleMonth.year}'),
                    year: _visibleMonth.year,
                    selectedMonth: _visibleMonth.month,
                    onPickMonth: _pickMonthFromGrid,
                  )
                : Column(
                    key: const ValueKey('days_view'),
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < weekdaysSingle.length; i++)
                            Expanded(
                              child: Text(
                                weekdaysSingle[i],
                                textAlign: TextAlign.center,
                                style: SabtText.footnoteMedium.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: _calendarGridHeight,
                        child: _CalendarMonthPager(
                          visibleMonth: _visibleMonth,
                          pickedDate: _pickedDate,
                          today: today,
                          viewModel: vm,
                          reducedMotion: reducedMotion,
                          onSelectDate: _selectDate,
                          onMonthSwiped: _onPagerMonthChanged,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CalendarMonthPager extends StatefulWidget {
  const _CalendarMonthPager({
    required this.visibleMonth,
    required this.pickedDate,
    required this.today,
    required this.viewModel,
    required this.reducedMotion,
    required this.onSelectDate,
    required this.onMonthSwiped,
  });

  final DateTime visibleMonth;
  final DateTime pickedDate;
  final DateTime today;
  final StudioViewModel viewModel;
  final bool reducedMotion;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<DateTime> onMonthSwiped;

  @override
  State<_CalendarMonthPager> createState() => _CalendarMonthPagerState();
}

class _CalendarMonthPagerState extends State<_CalendarMonthPager> {
  static const _initialPage = 1200;
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  late final DateTime _baseMonth;
  late final PageController _pageController;
  int? _animatingTargetPage;
  int? _lastSwipedPage;

  @override
  void initState() {
    super.initState();
    _baseMonth = DateTime(widget.visibleMonth.year, widget.visibleMonth.month);
    _pageController = PageController(initialPage: _initialPage);
  }

  int _pageForMonth(DateTime month) {
    final diff =
        (month.year - _baseMonth.year) * 12 + (month.month - _baseMonth.month);
    return _initialPage + diff;
  }

  DateTime _monthForPage(int page) =>
      DateTime(_baseMonth.year, _baseMonth.month + (page - _initialPage));

  @override
  void didUpdateWidget(covariant _CalendarMonthPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIdx =
        oldWidget.visibleMonth.year * 12 + oldWidget.visibleMonth.month;
    final newIdx = widget.visibleMonth.year * 12 + widget.visibleMonth.month;
    if (oldIdx == newIdx || !_pageController.hasClients) return;

    final targetPage = _pageForMonth(widget.visibleMonth);
    if (_lastSwipedPage == targetPage) {
      _lastSwipedPage = null;
      return;
    }
    _lastSwipedPage = null;

    final currentPage = _pageController.page;
    if (currentPage != null && (currentPage - targetPage).abs() < 0.001) return;

    final distance = currentPage == null ? 1 : (targetPage - currentPage).abs();
    if (widget.reducedMotion || distance > 3) {
      _animatingTargetPage = null;
      _pageController.jumpToPage(targetPage);
      return;
    }

    _animatingTargetPage = targetPage;
    unawaited(
      _pageController
          .animateToPage(
            targetPage,
            duration: const Duration(milliseconds: 240),
            curve: _easeOut,
          )
          .whenComplete(() {
            if (_animatingTargetPage == targetPage) {
              _animatingTargetPage = null;
            }
          }),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollStartNotification>(
      onNotification: (notification) {
        if (notification.dragDetails != null) {
          _animatingTargetPage = null;
        }
        return false;
      },
      child: PageView.builder(
        controller: _pageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (page) {
          if (_animatingTargetPage != null) {
            if (page == _animatingTargetPage) {
              _animatingTargetPage = null;
            }
            return;
          }
          _lastSwipedPage = page;
          widget.onMonthSwiped(_monthForPage(page));
        },
        itemBuilder: (context, page) {
          final month = _monthForPage(page);
          return RepaintBoundary(
            child: _MonthGrid(
              month: month,
              pickedDate: widget.pickedDate,
              today: widget.today,
              viewModel: widget.viewModel,
              onSelectDate: widget.onSelectDate,
            ),
          );
        },
      ),
    );
  }
}

class _PlainArrowButton extends StatelessWidget {
  const _PlainArrowButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(color: c.border),
    );

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          color: c.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            customBorder: shape,
            child: SizedBox.square(
              dimension: 38,
              child: Center(child: Icon(icon, size: 16, color: c.textPrimary)),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthPickerGrid extends StatelessWidget {
  const _MonthPickerGrid({
    super.key,
    required this.year,
    required this.selectedMonth,
    required this.onPickMonth,
  });

  final int year;
  final int selectedMonth;
  final ValueChanged<int> onPickMonth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final months = RuDates.monthsNominativeFor(context.lang);

    return Column(
      children: [
        for (var row = 0; row < 4; row++) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                if (col > 0) const SizedBox(width: 8),
                Expanded(
                  child: _MonthTile(
                    label: months[row * 3 + col],
                    selected: selectedMonth == row * 3 + col + 1,
                    onTap: () => onPickMonth(row * 3 + col + 1),
                    colors: c,
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final SabtColors colors;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(SabtRadius.tile);

    return Material(
      color: selected ? colors.primary : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (selected ? SabtText.calloutStrong : SabtText.callout)
                .copyWith(
                  color: selected ? colors.onPrimary : colors.textPrimary,
                ),
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.pickedDate,
    required this.today,
    required this.viewModel,
    required this.onSelectDate,
  });

  final DateTime month;
  final DateTime pickedDate;
  final DateTime today;
  final StudioViewModel viewModel;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(month.year, month.month);
    final leadingBlanks = firstOfMonth.weekday - 1; // Пн = 0 .. Вс = 6
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final c = context.colors;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => Column(
        children: [
          for (var row = 0; row < 6; row++) ...[
            if (row > 0) const SizedBox(height: 6),
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _buildSlot(
                      dayNumber: row * 7 + col - leadingBlanks + 1,
                      daysInMonth: daysInMonth,
                      colors: c,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlot({
    required int dayNumber,
    required int daysInMonth,
    required SabtColors colors,
  }) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 44);
    }
    final date = DateTime(month.year, month.month, dayNumber);
    return _CalendarDayCell(
      date: date,
      selected: RuDates.isSameDay(date, pickedDate),
      isToday: RuDates.isSameDay(date, today),
      isDayOff: viewModel.isWorkDayOff(date),
      bookingsCount: viewModel.appointmentsCountOnDate(date),
      colors: colors,
      onTap: () => onSelectDate(date),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.isDayOff,
    required this.bookingsCount,
    required this.colors,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final bool isDayOff;
  final int bookingsCount;
  final SabtColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final BorderSide side;
    final Color textColor;

    if (selected) {
      bg = colors.primary;
      side = BorderSide.none;
      textColor = colors.onPrimary;
    } else if (isToday) {
      bg = Colors.transparent;
      side = BorderSide(color: colors.primary, width: 1.25);
      textColor = colors.primaryText;
    } else if (isDayOff) {
      bg = Colors.transparent;
      side = BorderSide.none;
      textColor = colors.textTertiary;
    } else {
      bg = Colors.transparent;
      side = BorderSide.none;
      textColor = colors.textPrimary;
    }

    final hasBookings = bookingsCount > 0;
    final dotColor = selected
        ? colors.onPrimary.withValues(alpha: 0.9)
        : colors.primary;

    final lang = context.lang;
    final l10n = context.l10n;
    final semanticParts = [
      '${RuDates.weekdayFull(date, lang: lang)}, ${RuDates.dayMonth(date, lang: lang)}',
      if (isToday) l10n.todayLower,
      if (hasBookings) l10n.appointmentsCountWords(bookingsCount),
      if (isDayOff) l10n.dayOffLower,
    ];

    return Semantics(
      button: true,
      selected: selected,
      label: semanticParts.join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        height: 44,
        child: Center(
          child: SizedBox.square(
            dimension: 42,
            child: Material(
              color: bg,
              shape: CircleBorder(side: side),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style:
                          (selected || isToday
                                  ? SabtText.calloutStrong
                                  : SabtText.callout)
                              .copyWith(
                                color: textColor,
                                fontFeatures: SabtText.tabular,
                              ),
                    ),
                    if (hasBookings)
                      Positioned(
                        bottom: 4,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 4),
                        ),
                      ),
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

class _QuickDatePill extends StatelessWidget {
  const _QuickDatePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.chip);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SabtSize.minTouch),
        child: Center(
          child: Material(
            color: selected ? c.primaryTint : c.bg,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: selected ? c.primary : c.border),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Container(
                height: 38,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (selected
                              ? SabtText.footnoteStrong
                              : SabtText.footnoteMedium)
                          .copyWith(
                            color: selected ? c.onPrimaryTint : c.textPrimary,
                          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
