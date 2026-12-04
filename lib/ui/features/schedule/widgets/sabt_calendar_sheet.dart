import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/utils/ru_dates.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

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

class _SabtCalendarSheetBodyState extends State<_SabtCalendarSheetBody>
    with SingleTickerProviderStateMixin {
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);
  static const _weekdaysSingle = ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'];

  late DateTime _pickedDate;
  late DateTime _visibleMonth;
  late final AnimationController _enterController;
  late final Animation<double> _enterFade;
  late final Animation<Offset> _enterSlide;

  /// Направление анимации смены месяца: `+1` (вперёд), `-1` (назад).
  int _monthDirection = 1;
  bool _pickingMonthYear = false;

  @override
  void initState() {
    super.initState();
    _pickedDate = RuDates.dateOnly(widget.viewModel.selectedDate);
    _visibleMonth = DateTime(_pickedDate.year, _pickedDate.month);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    final curved = CurvedAnimation(parent: _enterController, curve: _easeOut);
    _enterFade = Tween<double>(begin: 0, end: 1).animate(curved);
    _enterSlide = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(curved);

    _enterController.forward();
    _loadVisibleMonthCounts();
  }

  void _loadVisibleMonthCounts() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month);
    final lastDay = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);
    unawaited(widget.viewModel.loadCountsForRange(from: firstDay, to: lastDay));
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    if (delta == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _monthDirection = delta > 0 ? 1 : -1;
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
    _loadVisibleMonthCounts();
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
    _loadVisibleMonthCounts();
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
    if (monthChanged) _loadVisibleMonthCounts();
  }

  List<DateTime?> _buildMonthSlots(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month);
    final leadingBlanks = firstOfMonth.weekday - 1; // Пн = 0 .. Вс = 6
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final totalUsed = leadingBlanks + daysInMonth;
    final rows = ((totalUsed + 6) ~/ 7).clamp(5, 6);
    final totalSlots = rows * 7;

    return List<DateTime?>.generate(totalSlots, (index) {
      final dayNumber = index - leadingBlanks + 1;
      if (dayNumber < 1 || dayNumber > daysInMonth) return null;
      return DateTime(month.year, month.month, dayNumber);
    }, growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = widget.viewModel;
    final today = vm.todayDate;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final quickOptions = [
      ('Вчера', today.subtract(const Duration(days: 1))),
      ('Сегодня', today),
      ('Завтра', today.add(const Duration(days: 1))),
    ];

    final monthKey = ValueKey(_visibleMonth.year * 12 + _visibleMonth.month);
    final slots = _buildMonthSlots(_visibleMonth);

    Widget buildContent() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < quickOptions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _QuickDatePill(
                  label: quickOptions[i].$1,
                  selected: RuDates.isSameDay(quickOptions[i].$2, _pickedDate),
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
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRect(
                      child: AnimatedSwitcher(
                        duration: switchDuration,
                        switchInCurve: _easeOut,
                        switchOutCurve: _easeOut,
                        child: Text(
                          _pickingMonthYear
                              ? '${_visibleMonth.year} г.'
                              : RuDates.monthYear(_visibleMonth),
                          key: ValueKey(
                            '${_pickingMonthYear}_${_visibleMonth.year}_${_visibleMonth.month}',
                          ),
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
              tooltip: _pickingMonthYear
                  ? 'Предыдущий год'
                  : 'Предыдущий месяц',
              icon: AppIcons.chevronLeft,
              onPressed: () =>
                  _pickingMonthYear ? _shiftYear(-1) : _shiftMonth(-1),
            ),
            const SizedBox(width: 4),
            _PlainArrowButton(
              tooltip: _pickingMonthYear ? 'Следующий год' : 'Следующий месяц',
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
          switchOutCurve: _easeOut,
          child: _pickingMonthYear
              ? _MonthPickerGrid(
                  key: ValueKey('months_${_visibleMonth.year}'),
                  year: _visibleMonth.year,
                  selectedMonth: _visibleMonth.month,
                  onPickMonth: _pickMonthFromGrid,
                )
              : RepaintBoundary(
                  key: const ValueKey('days_view'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity.abs() < 240) return;
                      _shiftMonth(velocity < 0 ? 1 : -1);
                    },
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (var i = 0; i < _weekdaysSingle.length; i++)
                              Expanded(
                                child: Text(
                                  _weekdaysSingle[i],
                                  textAlign: TextAlign.center,
                                  style: SabtText.footnoteMedium.copyWith(
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRect(
                          child: AnimatedSwitcher(
                            duration: switchDuration,
                            switchInCurve: _easeOut,
                            switchOutCurve: _easeOut,
                            transitionBuilder: (child, animation) {
                              final isIncoming = child.key == monthKey;
                              final beginDx = isIncoming
                                  ? 0.14 * _monthDirection
                                  : -0.14 * _monthDirection;
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: Offset(beginDx, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            child: _MonthGrid(
                              key: monthKey,
                              slots: slots,
                              pickedDate: _pickedDate,
                              today: today,
                              viewModel: vm,
                              onSelectDate: _selectDate,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );

    return SabtSheet(
      title: 'Выберите дату',
      showDividers: false,
      circularCloseButton: true,
      footer: SabtButton(
        label: 'Показать ${RuDates.weekdayDayMonth(_pickedDate)}',
        expand: true,
        onPressed: () => Navigator.of(context).pop(_pickedDate),
      ),
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final body = buildContent();
          return reducedMotion
              ? body
              : FadeTransition(
                  opacity: _enterFade,
                  child: SlideTransition(position: _enterSlide, child: body),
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
                    label: RuDates.monthsNominative[row * 3 + col],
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
    super.key,
    required this.slots,
    required this.pickedDate,
    required this.today,
    required this.viewModel,
    required this.onSelectDate,
  });

  final List<DateTime?> slots;
  final DateTime pickedDate;
  final DateTime today;
  final StudioViewModel viewModel;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final rows = slots.length ~/ 7;

    return Column(
      children: [
        for (var row = 0; row < rows; row++) ...[
          if (row > 0) const SizedBox(height: 6),
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: switch (slots[row * 7 + col]) {
                    final DateTime date => _CalendarDayCell(
                      date: date,
                      selected: RuDates.isSameDay(date, pickedDate),
                      isToday: RuDates.isSameDay(date, today),
                      isDayOff: viewModel.isWorkDayOff(date),
                      bookingsCount: viewModel.appointmentsCountOnDate(date),
                      onTap: () => onSelectDate(date),
                    ),
                    null => const SizedBox(height: 44),
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CalendarDayCell extends StatefulWidget {
  const _CalendarDayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.isDayOff,
    required this.bookingsCount,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final bool isDayOff;
  final int bookingsCount;
  final VoidCallback onTap;

  @override
  State<_CalendarDayCell> createState() => _CalendarDayCellState();
}

class _CalendarDayCellState extends State<_CalendarDayCell> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final Color bg;
    final Border? border;
    final Color textColor;

    if (widget.selected) {
      bg = c.primary;
      border = null;
      textColor = c.onPrimary;
    } else if (widget.isToday) {
      bg = Colors.transparent;
      border = Border.all(color: c.primary, width: 1.25);
      textColor = c.primaryText;
    } else if (widget.isDayOff) {
      bg = Colors.transparent;
      border = null;
      textColor = c.textTertiary;
    } else {
      bg = Colors.transparent;
      border = null;
      textColor = c.textPrimary;
    }

    final hasBookings = widget.bookingsCount > 0;
    final dotColor = widget.selected
        ? c.onPrimary.withValues(alpha: 0.9)
        : c.primary;

    final semanticParts = [
      '${RuDates.weekdayFull(widget.date)}, ${RuDates.dayMonth(widget.date)}',
      if (widget.isToday) 'сегодня',
      if (hasBookings)
        '${widget.bookingsCount} ${RuDates.plural(widget.bookingsCount, 'запись', 'записи', 'записей')}',
      if (widget.isDayOff) 'выходной',
    ];

    return Semantics(
      button: true,
      selected: widget.selected,
      label: semanticParts.join(', '),
      onTap: widget.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedScale(
              scale: _pressed && !reducedMotion ? 0.9 : 1.0,
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: border,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      '${widget.date.day}',
                      style:
                          (widget.selected || widget.isToday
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
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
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
