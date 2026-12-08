import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/formatters.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/domain/models/studio_models.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Открывает шторку создания новой или быстрой записи в реальной БД Sabt.
/// Возвращает `true`, если запись была успешно создана.
Future<bool?> showBookingSheet(
  BuildContext context, {
  required StudioViewModel viewModel,
  String? prefillTime,
  BookingMode initialMode = BookingMode.standard,
}) {
  return showSabtSheet<bool>(
    context,
    builder: (_) => _BookingSheetBody(
      parentContext: context,
      viewModel: viewModel,
      prefillTime: prefillTime,
      initialMode: initialMode,
    ),
  );
}

class _BookingSheetBody extends StatefulWidget {
  const _BookingSheetBody({
    required this.parentContext,
    required this.viewModel,
    this.prefillTime,
    required this.initialMode,
  });

  final BuildContext parentContext;
  final StudioViewModel viewModel;
  final String? prefillTime;
  final BookingMode initialMode;

  @override
  State<_BookingSheetBody> createState() => _BookingSheetBodyState();
}

enum _DayPeriod {
  morning,
  day,
  evening;

  static _DayPeriod fromMinutes(int minutes) {
    final hour = minutes ~/ 60;
    if (hour < 12) return _DayPeriod.morning;
    if (hour < 17) return _DayPeriod.day;
    return _DayPeriod.evening;
  }
}

class _BookingSheetBodyState extends State<_BookingSheetBody> {
  late BookingMode _mode;
  String? _selectedServiceId;
  late String _selectedTime;
  late _DayPeriod _selectedPeriod;
  late bool _timeManuallyPicked;
  bool _submitting = false;
  String? _error;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final activeServices = widget.viewModel.activeServices;
    _selectedServiceId = activeServices.isNotEmpty
        ? activeServices.first.id
        : null;
    final initialDuration = activeServices.isNotEmpty
        ? activeServices.first.durationMinutes
        : 30;
    final availableSlots = widget.viewModel.bookingSlotsForDuration(
      initialDuration,
    );
    _selectedTime =
        widget.prefillTime ??
        (availableSlots.isNotEmpty ? availableSlots.first : '10:00');
    _timeManuallyPicked = widget.prefillTime != null;
    _selectedPeriod = _DayPeriod.fromMinutes(
      _parseTimeMinutes(_selectedTime) ?? 10 * 60,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  ServiceItem? _findSelectedService(List<ServiceItem> activeServices) {
    if (_selectedServiceId == null) return null;
    for (final s in activeServices) {
      if (s.id == _selectedServiceId) return s;
    }
    return activeServices.isNotEmpty ? activeServices.first : null;
  }

  Future<void> _openServicePicker(
    List<ServiceItem> activeServices,
    String? currentServiceId,
  ) async {
    FocusScope.of(context).unfocus();
    final pickedId = await showSabtSheet<String>(
      context,
      builder: (_) => _ServicePickerSheet(
        services: activeServices,
        selectedId: currentServiceId,
      ),
    );
    if (pickedId != null && mounted) {
      setState(() {
        _selectedServiceId = pickedId;
        if (!_timeManuallyPicked) {
          final nextService = _findSelectedService(activeServices);
          final nextDuration = nextService?.durationMinutes ?? 30;
          final currentMins = _parseTimeMinutes(_selectedTime) ?? 10 * 60;
          if (widget.viewModel.hasAppointmentConflict(
            currentMins,
            nextDuration,
          )) {
            final nextSlots = widget.viewModel.bookingSlotsForDuration(
              nextDuration,
            );
            if (nextSlots.isNotEmpty) {
              _selectedTime = nextSlots.first;
              _selectedPeriod = _DayPeriod.fromMinutes(
                _parseTimeMinutes(_selectedTime) ?? 10 * 60,
              );
            }
          }
        }
      });
    }
  }

  static int? _parseTimeMinutes(String raw) {
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  static Map<_DayPeriod, List<BookingTimeSlot>> _groupSlotsByPeriod(
    List<BookingTimeSlot> slots,
    String selectedTime,
    bool selectedIsBusy,
  ) {
    final grouped = <_DayPeriod, List<BookingTimeSlot>>{
      _DayPeriod.morning: <BookingTimeSlot>[],
      _DayPeriod.day: <BookingTimeSlot>[],
      _DayPeriod.evening: <BookingTimeSlot>[],
    };
    final byTime = <String, BookingTimeSlot>{
      for (final slot in slots) slot.time: slot,
    };
    byTime.putIfAbsent(
      selectedTime,
      () => BookingTimeSlot(time: selectedTime, isBusy: selectedIsBusy),
    );
    final sorted = byTime.values.toList()
      ..sort(
        (a, b) => (_parseTimeMinutes(a.time) ?? 0).compareTo(
          _parseTimeMinutes(b.time) ?? 0,
        ),
      );
    for (final slot in sorted) {
      final mins = _parseTimeMinutes(slot.time);
      if (mins == null) continue;
      grouped[_DayPeriod.fromMinutes(mins)]!.add(slot);
    }
    return grouped;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final activeServices = widget.viewModel.activeServices;
    final selectedService = _findSelectedService(activeServices);
    final e164Phone = TjPhone.e164(_phoneController.text) ?? '';

    if (_mode == BookingMode.standard &&
        _phoneController.text.trim().isNotEmpty &&
        e164Phone.isEmpty) {
      setState(() => _error = context.l10n.errPhoneAll9Digits);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.viewModel.createAppointment(
        mode: _mode,
        serviceId: selectedService?.id,
        durationMinutes: selectedService?.durationMinutes ?? 30,
        time: _selectedTime,
        guestName: _nameController.text,
        guestPhone: e164Phone,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      if (widget.parentContext.mounted) {
        SabtToast.show(
          widget.parentContext,
          widget.parentContext.l10n.bookingAddedToast(_selectedTime),
        );
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final activeServices = widget.viewModel.activeServices;
    final currentService = _findSelectedService(activeServices);
    final durationMinutes = currentService?.durationMinutes ?? 30;
    final dayLabel = widget.viewModel.selectedDay.labelFor(lang);
    final startMinutes = _parseTimeMinutes(_selectedTime) ?? 10 * 60;
    final endTime = TimeRangeMinutes.formatMinutes(
      (startMinutes + durationMinutes).clamp(0, 23 * 60 + 59),
    );
    final hasConflict = widget.viewModel.hasAppointmentConflict(
      startMinutes,
      durationMinutes,
    );
    final timeGrid = widget.viewModel.bookingTimeGridForDuration(
      durationMinutes,
    );
    final slotsByPeriod = _groupSlotsByPeriod(
      timeGrid,
      _selectedTime,
      hasConflict,
    );

    return SabtSheet(
      title: l10n.newBookingTitle,
      footer: SabtButton(
        label: l10n.createBookingButton,
        expand: true,
        loading: _submitting,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SabtSegmented<BookingMode>(
            segments: [
              SabtSegment(
                BookingMode.standard,
                BookingMode.standard.labelFor(lang),
              ),
              SabtSegment(BookingMode.quick, BookingMode.quick.labelFor(lang)),
            ],
            value: _mode,
            onChanged: (next) => setState(() {
              _mode = next;
              _error = null;
            }),
          ),
          const SizedBox(height: SabtSpace.l),
          Text(
            l10n.serviceLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          if (activeServices.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(SabtRadius.button),
                border: Border.all(color: c.border),
              ),
              child: Text(
                l10n.noActiveServicesNotice,
                style: SabtText.footnote.copyWith(color: c.textSecondary),
              ),
            )
          else
            _ServiceSelectorField(
              service: currentService ?? activeServices.first,
              totalCount: activeServices.length,
              onTap: () =>
                  _openServicePicker(activeServices, currentService?.id),
            ),
          const SizedBox(height: SabtSpace.l),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.timeDayLabel(dayLabel),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.footnoteMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hasConflict ? c.warningBg : c.primaryTint,
                  borderRadius: BorderRadius.circular(SabtRadius.badge),
                ),
                child: Text(
                  '$_selectedTime – $endTime',
                  style: SabtText.captionStrong.copyWith(
                    color: hasConflict ? c.warning : c.onPrimaryTint,
                    fontFeatures: SabtText.tabular,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _PeriodTimeSlotsPicker(
            selectedPeriod: _selectedPeriod,
            selectedTime: _selectedTime,
            slotsByPeriod: slotsByPeriod,
            hasConflict: hasConflict,
            onPeriodChanged: (period) =>
                setState(() => _selectedPeriod = period),
            onTimeSelected: (time) {
              HapticFeedback.selectionClick();
              setState(() {
                _selectedTime = time;
                _timeManuallyPicked = true;
              });
            },
          ),
          const SizedBox(height: SabtSpace.l),
          if (_mode == BookingMode.standard) ...[
            Text(
              l10n.contactForBooking,
              style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              style: SabtText.input.copyWith(color: c.textPrimary),
              decoration: InputDecoration(hintText: l10n.nameHint),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [TjPhoneInputFormatter()],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              style: SabtText.input.copyWith(
                color: c.textPrimary,
                fontFeatures: SabtText.tabular,
              ),
              decoration: InputDecoration(
                hintText: '123 45 67 89',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+992',
                        style: SabtText.input.copyWith(
                          color: c.textTertiary,
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(width: 1, height: 22, color: c.border),
                    ],
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minHeight: 24),
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(SabtRadius.button),
                border: Border.all(color: c.border),
              ),
              child: Text.rich(
                TextSpan(
                  style: SabtText.footnote.copyWith(color: c.textSecondary),
                  children: [
                    TextSpan(text: l10n.quickBookingPrefix),
                    TextSpan(
                      text: _selectedTime,
                      style: SabtText.footnoteStrong.copyWith(
                        color: c.textPrimary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                    TextSpan(text: l10n.quickBookingSuffix),
                  ],
                ),
              ),
            ),
          const SizedBox(height: SabtSpace.l),
          Text(
            l10n.commentOptionalLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(hintText: l10n.commentHint),
          ),
          if (_error != null) ...[
            const SizedBox(height: SabtSpace.m),
            Text(
              _error!,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceSelectorField extends StatelessWidget {
  const _ServiceSelectorField({
    required this.service,
    required this.totalCount,
    required this.onTap,
  });

  final ServiceItem service;
  final int totalCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final radius = BorderRadius.circular(SabtRadius.button);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label: l10n.servicePickerSemantics(
        service.name,
        formatTjs(service.priceTjs),
        service.durationMinutes,
      ),
      onTap: handleTap,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: handleTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const SabtIconBadge(
                  icon: AppIcons.shop,
                  tone: SabtIconTone.violet,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.calloutStrong.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatTjs(service.priceTjs)} · ${service.durationMinutes} ${l10n.minUnit}',
                        style: SabtText.caption.copyWith(
                          color: c.textTertiary,
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                if (totalCount > 1) ...[
                  const SizedBox(width: 8),
                  Icon(AppIcons.chevronRight, size: 18, color: c.textTertiary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServicePickerSheet extends StatefulWidget {
  const _ServicePickerSheet({required this.services, required this.selectedId});

  final List<ServiceItem> services;
  final String? selectedId;

  @override
  State<_ServicePickerSheet> createState() => _ServicePickerSheetState();
}

class _ServicePickerSheetState extends State<_ServicePickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final showSearch = widget.services.length > 4;
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? widget.services
        : widget.services
              .where((s) => s.name.toLowerCase().contains(normalized))
              .toList(growable: false);

    return SabtSheet(
      title: l10n.chooseServiceTitle,
      showDividers: false,
      circularCloseButton: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showSearch) ...[
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              style: SabtText.input.copyWith(color: c.textPrimary),
              decoration: InputDecoration(
                hintText: l10n.searchServiceHint,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 10),
                  child: Icon(AppIcons.search, size: 18, color: c.textTertiary),
                ),
                prefixIconConstraints: const BoxConstraints(minHeight: 24),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: CloseGlyph(size: 16, color: c.textTertiary),
                      ),
              ),
            ),
            const SizedBox(height: SabtSpace.m),
          ],
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                l10n.noServicesFoundQuery(_query.trim()),
                textAlign: TextAlign.center,
                style: SabtText.footnote.copyWith(color: c.textTertiary),
              ),
            )
          else
            for (var i = 0; i < filtered.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _ServicePickerRow(
                service: filtered[i],
                selected: filtered[i].id == widget.selectedId,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop(filtered[i].id);
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _ServicePickerRow extends StatelessWidget {
  const _ServicePickerRow({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final ServiceItem service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.card);

    return Material(
      color: selected ? c.primaryTint.withValues(alpha: 0.55) : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: selected ? c.primary : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SabtText.calloutStrong.copyWith(
                        color: selected ? c.onPrimaryTint : c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${service.durationMinutes} ${context.l10n.minUnit}',
                      style: SabtText.caption.copyWith(
                        color: c.textTertiary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                formatTjs(service.priceTjs),
                style: SabtText.calloutStrong.copyWith(
                  color: selected ? c.primary : c.textPrimary,
                  fontFeatures: SabtText.tabular,
                ),
              ),
              const SizedBox(width: 10),
              if (selected)
                Icon(AppIcons.tickCircle, size: 20, color: c.primary)
              else
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.controlBorder, width: 1.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodTimeSlotsPicker extends StatelessWidget {
  const _PeriodTimeSlotsPicker({
    required this.selectedPeriod,
    required this.selectedTime,
    required this.slotsByPeriod,
    required this.hasConflict,
    required this.onPeriodChanged,
    required this.onTimeSelected,
  });

  final _DayPeriod selectedPeriod;
  final String selectedTime;
  final Map<_DayPeriod, List<BookingTimeSlot>> slotsByPeriod;
  final bool hasConflict;
  final ValueChanged<_DayPeriod> onPeriodChanged;
  final ValueChanged<String> onTimeSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final slots = slotsByPeriod[selectedPeriod] ?? const <BookingTimeSlot>[];
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtSegmented<_DayPeriod>(
          segments: [
            SabtSegment(_DayPeriod.morning, l10n.periodMorning),
            SabtSegment(_DayPeriod.day, l10n.periodDay),
            SabtSegment(_DayPeriod.evening, l10n.periodEvening),
          ],
          value: selectedPeriod,
          onChanged: onPeriodChanged,
        ),
        const SizedBox(height: 10),
        AnimatedSize(
          duration: duration,
          curve: const Cubic(0.23, 1, 0.32, 1),
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: const Cubic(0.23, 1, 0.32, 1),
            switchOutCurve: Curves.easeOut,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topLeft,
              children: [...previousChildren, ?currentChild],
            ),
            child: slots.isEmpty
                ? Container(
                    key: ValueKey('empty-${selectedPeriod.name}'),
                    width: double.infinity,
                    height: SabtSize.minTouch,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(SabtRadius.tile),
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      l10n.noSlotsInPeriod,
                      style: SabtText.footnote.copyWith(color: c.textTertiary),
                    ),
                  )
                : LayoutBuilder(
                    key: ValueKey('grid-${selectedPeriod.name}'),
                    builder: (context, constraints) {
                      const columns = 4;
                      const gap = 8.0;
                      final itemWidth =
                          (constraints.maxWidth - gap * (columns - 1)) /
                          columns;

                      return SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final slot in slots)
                              SizedBox(
                                width: itemWidth,
                                child: _TimeSlotTile(
                                  time: slot.time,
                                  selected: slot.time == selectedTime,
                                  busy: slot.isBusy,
                                  conflict:
                                      slot.time == selectedTime && hasConflict,
                                  onTap: () => onTimeSelected(slot.time),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
        if (hasConflict) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(AppIcons.warning, size: 15, color: c.warning),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.slotConflictWarning,
                  style: SabtText.caption.copyWith(color: c.warning),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TimeSlotTile extends StatelessWidget {
  const _TimeSlotTile({
    required this.time,
    required this.selected,
    required this.busy,
    required this.conflict,
    required this.onTap,
  });

  final String time;
  final bool selected;
  final bool busy;
  final bool conflict;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.tile);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 140);

    final bgColor = conflict
        ? c.warningBg
        : selected
        ? c.primary
        : busy
        ? c.bg
        : c.surface;
    final borderColor = conflict
        ? c.warning
        : selected
        ? c.primary
        : busy
        ? c.divider
        : c.border;
    final textColor = conflict
        ? c.warning
        : selected
        ? c.onPrimary
        : busy
        ? c.textTertiary
        : c.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: context.l10n.timeSlotSemantics(time, busy: busy),
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: const Cubic(0.23, 1, 0.32, 1),
        height: SabtSize.minTouch,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: radius,
          border: Border.all(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Center(
              child: Text(
                time,
                style:
                    (selected
                            ? SabtText.footnoteStrong
                            : busy
                            ? SabtText.footnote
                            : SabtText.footnoteMedium)
                        .copyWith(
                          color: textColor,
                          decoration: busy && !selected
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: c.textTertiary,
                          fontFeatures: SabtText.tabular,
                        ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
