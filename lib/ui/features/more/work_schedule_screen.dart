import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/domain/models/week_schedule.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Экран «График работы» по стандарту `app_business`:
/// готовые пресеты сверху, полоса рабочих дней Пн–Вс, часы работы шагом ±30 мин
/// (и точный выбор тапом по времени), отдельный переключатель перерыва с настройкой
/// его времени, режим «Разные часы по дням» и сохранение одним запросом.
class WorkScheduleScreen extends StatefulWidget {
  const WorkScheduleScreen({super.key, required this.viewModel});

  final StudioViewModel viewModel;

  @override
  State<WorkScheduleScreen> createState() => _WorkScheduleScreenState();
}

class _WorkScheduleScreenState extends State<WorkScheduleScreen> {
  WeekScheduleEditorState? _editor;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _syncFromViewModel(force: false);
    widget.viewModel.addListener(_onVmChanged);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onVmChanged);
    super.dispose();
  }

  void _onVmChanged() {
    if (_editor == null && widget.viewModel.workSchedule.isNotEmpty) {
      setState(() => _syncFromViewModel(force: false));
    }
  }

  void _syncFromViewModel({required bool force}) {
    if (!force && _editor != null) return;
    final days = widget.viewModel.workSchedule;
    if (days.isNotEmpty) {
      _editor = WeekScheduleEditorState.fromWorkDays(days);
    }
  }

  Future<void> _reload() async {
    setState(() => _error = null);
    await widget.viewModel.loadWorkSchedule();
    if (!mounted) return;
    setState(() => _syncFromViewModel(force: true));
  }

  Future<void> _confirmReset() async {
    final confirmed = await showSabtSheet<bool>(
      context,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        return SabtSheet(
          title: l10n.resetScheduleTitle,
          footer: Row(
            children: [
              Expanded(
                child: SabtButton(
                  label: l10n.cancel,
                  variant: SabtButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetCtx).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SabtButton(
                  label: l10n.resetScheduleButton,
                  variant: SabtButtonVariant.danger,
                  onPressed: () => Navigator.of(sheetCtx).pop(true),
                ),
              ),
            ],
          ),
          child: Text(
            l10n.resetScheduleBody,
            style: SabtText.footnote.copyWith(
              color: sheetCtx.colors.textSecondary,
            ),
          ),
        );
      },
    );
    if (confirmed == true && mounted && _editor != null) {
      setState(() {
        _error = null;
        _editor = _editor!.clearAll();
      });
    }
  }

  Future<void> _save() async {
    final current = _editor;
    if (current == null || !current.hasWorkingDays || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.viewModel.saveWorkSchedule(current.toWorkDays());
      if (!mounted) return;
      SabtToast.show(context, context.l10n.scheduleSavedToast);
      Navigator.of(context).pop();
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = err.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final schedule = vm.workSchedule;
        final editor = _editor;

        final showSaveBar =
            vm.canEditSchedule && schedule.isNotEmpty && editor != null;

        return Scaffold(
          backgroundColor: c.bg,
          appBar: AppBar(
            backgroundColor: c.bg,
            automaticallyImplyLeading: false,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: SabtSpace.m),
              child: Center(
                child: SabtIconButton(
                  tooltip: l10n.back,
                  icon: AppIcons.chevronLeft,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
            title: Text(
              l10n.workScheduleTitle,
              style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
            ),
            actions: [
              if (showSaveBar)
                Padding(
                  padding: const EdgeInsets.only(right: SabtSpace.m),
                  child: Center(
                    child: SabtIconButton(
                      tooltip: l10n.resetScheduleTooltip,
                      icon: AppIcons.refreshCircle,
                      onPressed: _saving ? null : _confirmReset,
                    ),
                  ),
                ),
            ],
          ),
          body: _buildContent(c, lang, l10n, vm, schedule, editor),
          bottomNavigationBar: showSaveBar
              ? _buildSaveFooter(c, l10n, hasDays: editor.hasWorkingDays)
              : null,
        );
      },
    );
  }

  Widget _buildContent(
    SabtColors c,
    AppLanguage lang,
    AppStrings l10n,
    StudioViewModel vm,
    List<WorkDay> schedule,
    WeekScheduleEditorState? editor,
  ) {
    if (vm.isLoadingSchedule && schedule.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.m,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: const [_ScheduleSkeleton()],
      );
    }

    if (vm.scheduleError != null && schedule.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.m,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: [
          _ScheduleStateCard(
            title: l10n.scheduleNotLoadedTitle,
            subtitle: vm.scheduleError!,
            actionLabel: l10n.retry,
            onAction: _reload,
          ),
        ],
      );
    }

    if (schedule.isEmpty || editor == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.m,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        children: [
          _ScheduleStateCard(
            title: l10n.scheduleEmptyTitle,
            subtitle: l10n.scheduleEmptySubtitle,
          ),
        ],
      );
    }

    final summary = editor.summaryLabelFor(lang);
    final dayNames = RuDates.weekdaysFullFor(lang);

    if (!vm.canEditSchedule) {
      return _ReadOnlyScheduleBody(
        schedule: schedule,
        summary: summary,
        onRefresh: _reload,
      );
    }

    return RefreshIndicator(
      color: c.primary,
      onRefresh: _reload,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.s,
          SabtSpace.screen,
          SabtSpace.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ScheduleSummaryBanner(summary: summary),
            const SizedBox(height: SabtSpace.l),
            _SchedulePresetGroup(
              selectedPreset: editor.preset,
              customHours: editor.customHoursLabelFor(lang),
              onSelectPreset: (p) {
                HapticFeedback.selectionClick();
                setState(() {
                  _error = null;
                  _editor = editor.choosePreset(p);
                });
              },
              onSelectCustom: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _error = null;
                  _editor = editor.chooseCustom();
                });
              },
            ),
            const SizedBox(height: SabtSpace.xl),
            _ScheduleDaysStrip(
              selectedDays: editor.selectedDays,
              onToggleDay: (d) {
                HapticFeedback.selectionClick();
                setState(() {
                  _error = null;
                  _editor = editor.toggleDay(d);
                });
              },
            ),
            const SizedBox(height: SabtSpace.l),
            if (!editor.perDay) ...[
              _DayHoursGroup(
                day: editor.commonDay,
                onChanged: (next) => setState(() {
                  _error = null;
                  _editor = editor.updateCommon(next);
                }),
              ),
              const SizedBox(height: SabtSpace.m),
              _PerDayToggleCard(
                enabled: false,
                onToggle: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _error = null;
                    _editor = editor.setPerDay(true);
                  });
                },
              ),
            ] else ...[
              _PerDayToggleCard(
                enabled: true,
                onToggle: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _error = null;
                    _editor = editor.setPerDay(false);
                  });
                },
              ),
              for (var i = 0; i < WorkDay.apiKeys.length; i++)
                if (editor.week[WorkDay.apiKeys[i]] case final day?) ...[
                  const SizedBox(height: SabtSpace.l),
                  Text(
                    dayNames[i].toUpperCase(),
                    style: SabtText.captionStrong.copyWith(
                      color: c.textTertiary,
                      letterSpacing: 0.48,
                    ),
                  ),
                  const SizedBox(height: SabtSpace.s),
                  _DayHoursGroup(
                    day: day,
                    semanticsPrefix: dayNames[i],
                    onChanged: (next) => setState(() {
                      _error = null;
                      _editor = editor.updateDay(WorkDay.apiKeys[i], next);
                    }),
                  ),
                ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSaveFooter(
    SabtColors c,
    AppStrings l10n, {
    required bool hasDays,
  }) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.divider)),
      ),
      padding: EdgeInsets.fromLTRB(
        SabtSpace.screen,
        SabtSpace.m,
        SabtSpace.screen,
        SabtSpace.l + safeBottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hasDays) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.enableAtLeastOneDay,
                textAlign: TextAlign.center,
                style: SabtText.footnoteMedium.copyWith(color: c.danger),
              ),
            ),
            const SizedBox(height: SabtSpace.s),
          ] else if (_error != null) ...[
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
            const SizedBox(height: SabtSpace.s),
          ],
          SabtButton(
            label: l10n.save,
            expand: true,
            loading: _saving,
            onPressed: hasDays && !_saving ? _save : null,
          ),
        ],
      ),
    );
  }
}

class _ScheduleSummaryBanner extends StatelessWidget {
  const _ScheduleSummaryBanner({required this.summary});

  final String summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          const SabtIconBadge(
            icon: AppIcons.clock,
            tone: SabtIconTone.amber,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.bodyStrong.copyWith(
                    color: c.textPrimary,
                    fontFeatures: SabtText.tabular,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.scheduleClientHint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.caption.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Группа готовых пресетов и пункта «Свой график» (как в `app_business`).
class _SchedulePresetGroup extends StatelessWidget {
  const _SchedulePresetGroup({
    required this.selectedPreset,
    required this.customHours,
    required this.onSelectPreset,
    required this.onSelectCustom,
  });

  final SchedulePreset? selectedPreset;
  final String? customHours;
  final ValueChanged<SchedulePreset> onSelectPreset;
  final VoidCallback onSelectCustom;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final l10n = context.l10n;
    return _GroupedContainer(
      children: [
        for (final preset in SchedulePreset.values)
          _PresetOptionRow(
            title: preset.titleFor(lang),
            hours: preset.hours,
            selected: selectedPreset == preset,
            onTap: () => onSelectPreset(preset),
          ),
        _PresetOptionRow(
          title: l10n.customScheduleOption,
          hours: selectedPreset == null ? customHours : null,
          selected: selectedPreset == null,
          onTap: onSelectCustom,
        ),
      ],
    );
  }
}

class _PresetOptionRow extends StatelessWidget {
  const _PresetOptionRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.hours,
  });

  final String title;
  final String? hours;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: hours == null ? title : '$title, $hours',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primaryTint : c.bg,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  _RadioDot(selected: selected),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style:
                          (selected ? SabtText.bodyStrong : SabtText.bodyMedium)
                              .copyWith(
                                color: selected
                                    ? c.onPrimaryTint
                                    : c.textPrimary,
                              ),
                    ),
                  ),
                  if (hours != null)
                    Text(
                      hours!,
                      style: SabtText.callout.copyWith(
                        color: selected ? c.onPrimaryTint : c.textTertiary,
                        fontFeatures: SabtText.tabular,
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

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : Colors.transparent,
        border: Border.all(
          color: selected ? c.primary : c.controlBorder,
          width: selected ? 6 : 1.5,
        ),
      ),
    );
  }
}

/// Заголовок «Рабочие дни» с числом выходных и 7 кнопок Пн–Вс в одну строку.
class _ScheduleDaysStrip extends StatelessWidget {
  const _ScheduleDaysStrip({
    required this.selectedDays,
    required this.onToggleDay,
  });

  final Set<int> selectedDays;
  final ValueChanged<int> onToggleDay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    const count = 7;
    final daysOff = count - selectedDays.length;
    final shortDays = RuDates.weekdaysShortFor(lang);
    final fullDays = RuDates.weekdaysFullFor(lang);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.workingDaysHeader,
                style: SabtText.captionStrong.copyWith(
                  color: c.textTertiary,
                  letterSpacing: 0.48,
                ),
              ),
            ),
            if (selectedDays.isNotEmpty)
              Text(
                daysOff == 0 ? l10n.noDaysOff : l10n.daysOffCount(daysOff),
                style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
              ),
          ],
        ),
        const SizedBox(height: SabtSpace.s),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = constraints.maxWidth >= count * 44 + (count - 1) * 6
                ? 6.0
                : 4.0;
            return Row(
              children: [
                for (var d = 0; d < count; d++) ...[
                  if (d > 0) SizedBox(width: gap),
                  Expanded(
                    child: _DayToggleTile(
                      label: shortDays[d],
                      fullName: fullDays[d],
                      selected: selectedDays.contains(d),
                      onTap: () => onToggleDay(d),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _DayToggleTile extends StatelessWidget {
  const _DayToggleTile({
    required this.label,
    required this.fullName,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String fullName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: selected ? BorderSide.none : BorderSide(color: c.border),
    );

    return Semantics(
      button: true,
      toggled: selected,
      label: fullName,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primary : c.bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox(
            height: SabtSize.minTouch,
            child: Center(
              child: Text(
                label,
                style: SabtText.footnoteStrong.copyWith(
                  color: selected ? c.onPrimary : c.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Карточка рабочих часов («Начало», «Конец») и перерыва («Перерыв» + тонкая настройка).
class _DayHoursGroup extends StatelessWidget {
  const _DayHoursGroup({
    required this.day,
    required this.onChanged,
    this.semanticsPrefix,
  });

  final DaySchedule day;
  final ValueChanged<DaySchedule> onChanged;
  final String? semanticsPrefix;

  Future<void> _pickExactTime(
    BuildContext context, {
    required String title,
    required int initialMinutes,
    required ValueChanged<int> onPicked,
  }) async {
    final picked = await _showTimeWheelSheet(
      context,
      title: title,
      initialMinutes: initialMinutes,
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    const step = DaySchedule.step;
    final start = day.startMinutes;
    final end = day.endMinutes;

    return _GroupedContainer(
      children: [
        _ScheduleTimeRow(
          title: l10n.shiftStartLabel,
          minute: start,
          semanticsPrefix: semanticsPrefix,
          onMinus: start > 0 ? () => onChanged(day.shiftStart(-step)) : null,
          onPlus: start < DaySchedule.latest - step
              ? () => onChanged(day.shiftStart(step))
              : null,
          onPickExact: () => _pickExactTime(
            context,
            title: l10n.workStartPickerTitle,
            initialMinutes: start,
            onPicked: (m) => onChanged(day.withStartMinutes(m)),
          ),
        ),
        _ScheduleTimeRow(
          title: l10n.shiftEndLabel,
          minute: end,
          semanticsPrefix: semanticsPrefix,
          onMinus: end > step ? () => onChanged(day.shiftEnd(-step)) : null,
          onPlus: end < DaySchedule.latest
              ? () => onChanged(day.shiftEnd(step))
              : null,
          onPickExact: () => _pickExactTime(
            context,
            title: l10n.workEndPickerTitle,
            initialMinutes: end,
            onPicked: (m) => onChanged(day.withEndMinutes(m)),
          ),
        ),
        _BreakToggleRow(
          label: day.breakLabel,
          enabled: day.hasBreak,
          semanticLabel: semanticsPrefix == null
              ? l10n.breakLabel
              : '${l10n.breakLabel}, $semanticsPrefix',
          onToggle: () {
            final next = day.toggleBreak();
            if (next == null) {
              SabtToast.show(context, l10n.shiftTooShortForBreak);
              return;
            }
            onChanged(next);
          },
        ),
        if (day.hasBreak) ...[
          Container(
            color: c.surface,
            child: _ScheduleTimeRow(
              title: l10n.breakStartLabel,
              minute: day.breakStartMinutes!,
              subtle: true,
              semanticsPrefix: semanticsPrefix,
              onMinus: day.canShiftBreakStartEarlier
                  ? () => onChanged(day.shiftBreakStart(-step))
                  : null,
              onPlus: day.canShiftBreakStartLater
                  ? () => onChanged(day.shiftBreakStart(step))
                  : null,
              onPickExact: () => _pickExactTime(
                context,
                title: l10n.breakStartLabel,
                initialMinutes: day.breakStartMinutes!,
                onPicked: (m) => onChanged(day.withBreakStartMinutes(m)),
              ),
            ),
          ),
          Container(
            color: c.surface,
            child: _ScheduleTimeRow(
              title: l10n.breakEndLabel,
              minute: day.breakEndMinutes!,
              subtle: true,
              semanticsPrefix: semanticsPrefix,
              onMinus: day.canShiftBreakEndEarlier
                  ? () => onChanged(day.shiftBreakEnd(-step))
                  : null,
              onPlus: day.canShiftBreakEndLater
                  ? () => onChanged(day.shiftBreakEnd(step))
                  : null,
              onPickExact: () => _pickExactTime(
                context,
                title: l10n.breakEndLabel,
                initialMinutes: day.breakEndMinutes!,
                onPicked: (m) => onChanged(day.withBreakEndMinutes(m)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Строка «Начало  − 09:00 +» (шаг 30 мин, тап по времени открывает точный выбор).
class _ScheduleTimeRow extends StatelessWidget {
  const _ScheduleTimeRow({
    required this.title,
    required this.minute,
    required this.onMinus,
    required this.onPlus,
    required this.onPickExact,
    this.subtle = false,
    this.semanticsPrefix,
  });

  final String title;
  final int minute;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback onPickExact;
  final bool subtle;
  final String? semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final time = TimeRangeMinutes.formatMinutes(minute);
    final labelBase = semanticsPrefix == null
        ? title
        : '$semanticsPrefix: $title';

    Widget stepButton(IconData icon, String tooltip, VoidCallback? onTap) {
      return SabtIconButton(
        tooltip: tooltip,
        icon: icon,
        size: 36,
        iconSize: 16,
        backgroundColor: subtle ? c.bg : c.surface,
        onPressed: onTap,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: subtle ? 52 : 56),
      child: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  title,
                  style:
                      (subtle ? SabtText.footnoteMedium : SabtText.bodyMedium)
                          .copyWith(
                            color: subtle ? c.textSecondary : c.textPrimary,
                          ),
                ),
              ),
            ),
            stepButton(
              AppIcons.minus,
              l10n.timeEarlierTooltip(labelBase),
              onMinus,
            ),
            Semantics(
              button: true,
              label: '$labelBase $time',
              liveRegion: true,
              onTap: onPickExact,
              excludeSemantics: true,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPickExact();
                },
                borderRadius: BorderRadius.circular(SabtRadius.buttonSmall),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 60,
                    minHeight: 36,
                  ),
                  child: Center(
                    child: Text(
                      time,
                      textAlign: TextAlign.center,
                      style:
                          (subtle
                                  ? SabtText.calloutStrong
                                  : SabtText.bodyStrong)
                              .copyWith(
                                color: c.textPrimary,
                                fontFeatures: SabtText.tabular,
                              ),
                    ),
                  ),
                ),
              ),
            ),
            stepButton(AppIcons.plus, l10n.timeLaterTooltip(labelBase), onPlus),
          ],
        ),
      ),
    );
  }
}

class _BreakToggleRow extends StatelessWidget {
  const _BreakToggleRow({
    required this.label,
    required this.enabled,
    required this.semanticLabel,
    required this.onToggle,
  });

  final String label;
  final bool enabled;
  final String semanticLabel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onToggle();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.breakLabel,
                      style: SabtText.bodyMedium.copyWith(color: c.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: SabtText.footnote.copyWith(
                        color: enabled ? c.primaryText : c.textTertiary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SabtSwitch(
                value: enabled,
                semanticLabel: semanticLabel,
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerDayToggleCard extends StatelessWidget {
  const _PerDayToggleCard({required this.enabled, required this.onToggle});

  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    return _GroupedContainer(
      children: [
        InkWell(
          onTap: onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.differentHoursPerDay,
                          style: SabtText.bodyMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.configureEachDaySeparately,
                          style: SabtText.caption.copyWith(
                            color: c.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SabtSwitch(
                    value: enabled,
                    semanticLabel: l10n.differentHoursPerDay,
                    onChanged: (_) => onToggle(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Чистая сгруппированная карточка с разделителями 1px (как `SabtGroup` в `app_business`).
class _GroupedContainer extends StatelessWidget {
  const _GroupedContainer({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.card);

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: radius,
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: c.divider),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Режим «только просмотр» для сотрудника без прав редактирования графика.
class _ReadOnlyScheduleBody extends StatelessWidget {
  const _ReadOnlyScheduleBody({
    required this.schedule,
    required this.summary,
    required this.onRefresh,
  });

  final List<WorkDay> schedule;
  final String summary;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;

    return RefreshIndicator(
      color: c.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          SabtSpace.screen,
          SabtSpace.s,
          SabtSpace.screen,
          SabtSpace.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _ScheduleSummaryBanner(summary: summary),
          const SizedBox(height: SabtSpace.l),
          _GroupedContainer(
            children: [
              for (final day in schedule)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: day.isOpen ? c.primaryTint : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(
                            SabtRadius.buttonSmall,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          day.shortNameFor(lang),
                          style: SabtText.footnoteStrong.copyWith(
                            color: day.isOpen
                                ? c.onPrimaryTint
                                : c.textTertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          day.dayNameFor(lang),
                          style: SabtText.bodyMedium.copyWith(
                            color: day.isOpen ? c.textPrimary : c.textTertiary,
                          ),
                        ),
                      ),
                      Text(
                        _formatReadOnlyHours(day, lang, l10n),
                        style: SabtText.footnoteMedium.copyWith(
                          color: day.isOpen ? c.textSecondary : c.textTertiary,
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatReadOnlyHours(WorkDay day, AppLanguage lang, AppStrings l10n) {
    if (!day.isOpen) return l10n.dayOffTitle;
    final parsed = DaySchedule.fromIntervals(day.intervals);
    if (parsed == null) return day.hoursLabelFor(lang);
    if (parsed.hasBreak) {
      return l10n.readOnlyWithBreak(parsed.hours, parsed.breakLabel);
    }
    return parsed.hours;
  }
}

Future<int?> _showTimeWheelSheet(
  BuildContext context, {
  required String title,
  required int initialMinutes,
}) {
  final clamped = initialMinutes.clamp(0, 23 * 60 + 59);
  final initHour = clamped ~/ 60;
  final initMin = clamped % 60;
  final minuteInterval = initMin % 15 == 0 ? 15 : (initMin % 5 == 0 ? 5 : 1);

  var selectedMinutes = clamped;

  return showSabtSheet<int>(
    context,
    builder: (sheetCtx) => SabtSheet(
      title: title,
      showDividers: false,
      circularCloseButton: true,
      footer: SabtButton(
        label: sheetCtx.l10n.select,
        expand: true,
        onPressed: () => Navigator.of(sheetCtx).pop(selectedMinutes),
      ),
      child: SizedBox(
        height: 200,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          use24hFormat: true,
          minuteInterval: minuteInterval,
          initialDateTime: DateTime(2026, 1, 1, initHour, initMin),
          onDateTimeChanged: (dt) {
            selectedMinutes = dt.hour * 60 + dt.minute;
          },
        ),
      ),
    ),
  );
}

class _ScheduleSkeleton extends StatelessWidget {
  const _ScheduleSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                bar(36, 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(130, 14),
                      const SizedBox(height: 8),
                      bar(90, 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ScheduleStateCard extends StatelessWidget {
  const _ScheduleStateCard({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: SabtText.bodyStrong.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: SabtText.footnote.copyWith(color: c.textTertiary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            SabtButton(
              label: actionLabel!,
              variant: SabtButtonVariant.tint,
              size: SabtButtonSize.small,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
