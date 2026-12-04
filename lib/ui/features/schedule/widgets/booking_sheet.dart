import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/formatters.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/domain/models/appointment.dart';
import 'package:sabt_lite/domain/models/studio_models.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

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

class _BookingSheetBodyState extends State<_BookingSheetBody> {
  late BookingMode _mode;
  String? _selectedServiceId;
  late String _selectedTime;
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
    final freeSlots = widget.viewModel.selectedDayFreeSlots;
    _selectedTime =
        widget.prefillTime ??
        (freeSlots.isNotEmpty ? freeSlots.first : '10:00');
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
      setState(() => _selectedServiceId = pickedId);
    }
  }

  Future<void> _openTimePicker() async {
    FocusScope.of(context).unfocus();
    final initialMinutes = _parseTimeMinutes(_selectedTime) ?? 10 * 60;
    final pickedMinutes = await _showExactTimePicker(
      context,
      initialMinutes: initialMinutes,
    );
    if (pickedMinutes != null && mounted) {
      setState(
        () => _selectedTime = TimeRangeMinutes.formatMinutes(pickedMinutes),
      );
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

  /// Отбирает до 4 компактных отрезков дня из свободных окон (приоритет: 10:00, 12:00, 14:00, 16:00).
  static List<String> _pickQuickIntervals(List<String> freeSlots) {
    if (freeSlots.length <= 4) return freeSlots;
    const anchors = ['10:00', '12:00', '14:00', '16:00', '18:00'];
    final picked = <String>[];
    for (final anchor in anchors) {
      if (freeSlots.contains(anchor)) {
        picked.add(anchor);
        if (picked.length == 4) return picked;
      }
    }

    // Если части якорных часов нет среди свободных — добираем слоты с шагом >= 2 ч.
    for (final slot in freeSlots) {
      if (picked.contains(slot)) continue;
      final mins = _parseTimeMinutes(slot);
      if (mins == null) continue;
      final farEnough = picked.every((p) {
        final pm = _parseTimeMinutes(p);
        return pm == null || (mins - pm).abs() >= 120;
      });
      if (farEnough) {
        picked.add(slot);
        if (picked.length == 4) break;
      }
    }

    picked.sort((a, b) {
      final ma = _parseTimeMinutes(a) ?? 0;
      final mb = _parseTimeMinutes(b) ?? 0;
      return ma.compareTo(mb);
    });
    return picked;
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
      setState(() => _error = 'Введите все 9 цифр номера после +992');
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
          'Запись на $_selectedTime добавлена',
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
    final activeServices = widget.viewModel.activeServices;
    final currentService = _findSelectedService(activeServices);
    final durationMinutes = currentService?.durationMinutes ?? 30;
    final quickSlots = _pickQuickIntervals(widget.viewModel.bookingFreeSlots);
    final dayLabel = widget.viewModel.selectedDay.label;
    final startMinutes = _parseTimeMinutes(_selectedTime) ?? 10 * 60;
    final endTime = TimeRangeMinutes.formatMinutes(
      (startMinutes + durationMinutes).clamp(0, 23 * 60 + 59),
    );
    final hasConflict = widget.viewModel.hasAppointmentConflict(
      startMinutes,
      durationMinutes,
    );

    return SabtSheet(
      title: 'Новая запись',
      footer: SabtButton(
        label: 'Создать запись',
        expand: true,
        loading: _submitting,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SabtSegmented<BookingMode>(
            segments: const [
              SabtSegment(BookingMode.standard, 'С именем'),
              SabtSegment(BookingMode.quick, 'Быстрая (без имени)'),
            ],
            value: _mode,
            onChanged: (next) => setState(() {
              _mode = next;
              _error = null;
            }),
          ),
          const SizedBox(height: SabtSpace.l),
          Text(
            'Услуга',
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
                'Активных услуг пока нет — запись будет создана на 30 мин.',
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
          Text(
            'Время · $dayLabel',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          _TimeSelectorField(
            startTime: _selectedTime,
            endTime: endTime,
            hasConflict: hasConflict,
            onTap: _openTimePicker,
          ),
          if (quickSlots.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < quickSlots.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _TimeChip(
                      time: quickSlots[i],
                      selected: quickSlots[i] == _selectedTime,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedTime = quickSlots[i]);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: SabtSpace.l),
          if (_mode == BookingMode.standard) ...[
            Text(
              'Контакт для записи',
              style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              style: SabtText.input.copyWith(color: c.textPrimary),
              decoration: const InputDecoration(hintText: 'Имя'),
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
                    const TextSpan(text: 'Быстрая запись сразу займёт слот '),
                    TextSpan(
                      text: _selectedTime,
                      style: SabtText.footnoteStrong.copyWith(
                        color: c.textPrimary,
                        fontFeatures: SabtText.tabular,
                      ),
                    ),
                    const TextSpan(text: ' без ввода имени и телефона.'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: SabtSpace.l),
          Text(
            'Комментарий (необязательно)',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Например: просил напомнить за час',
            ),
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
    final radius = BorderRadius.circular(SabtRadius.button);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label:
          'Услуга: ${service.name}, ${formatTjs(service.priceTjs)}, ${service.durationMinutes} мин. Нажмите, чтобы выбрать другую',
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
                        '${formatTjs(service.priceTjs)} · ${service.durationMinutes} мин',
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
    final showSearch = widget.services.length > 4;
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? widget.services
        : widget.services
              .where((s) => s.name.toLowerCase().contains(normalized))
              .toList(growable: false);

    return SabtSheet(
      title: 'Выберите услугу',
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
                hintText: 'Поиск услуги',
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
                'По запросу «${_query.trim()}» услуг не найдено',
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
                      '${service.durationMinutes} мин',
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

class _TimeSelectorField extends StatelessWidget {
  const _TimeSelectorField({
    required this.startTime,
    required this.endTime,
    required this.hasConflict,
    required this.onTap,
  });

  final String startTime;
  final String endTime;
  final bool hasConflict;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.button);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label:
          'Время: $startTime – $endTime. Нажмите, чтобы выбрать точное время',
      onTap: handleTap,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: hasConflict ? c.warning : c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: handleTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SabtIconBadge(
                  icon: AppIcons.clock,
                  tone: hasConflict ? SabtIconTone.amber : SabtIconTone.violet,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$startTime – $endTime',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.calloutStrong.copyWith(
                          color: c.textPrimary,
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasConflict
                            ? 'Пересекается с существующей записью'
                            : 'Нажмите, чтобы выбрать точное время',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.caption.copyWith(
                          color: hasConflict ? c.warning : c.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(AppIcons.chevronRight, size: 18, color: c.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<int?> _showExactTimePicker(
  BuildContext context, {
  required int initialMinutes,
}) {
  final clamped = initialMinutes.clamp(0, 23 * 60 + 59);
  final initHour = clamped ~/ 60;
  final initMin = clamped % 60;
  final minuteInterval = initMin % 5 == 0 ? 5 : 1;
  var selectedMinutes = clamped;

  return showSabtSheet<int>(
    context,
    builder: (sheetCtx) => SabtSheet(
      title: 'Выберите время',
      showDividers: false,
      circularCloseButton: true,
      footer: SabtButton(
        label: 'Выбрать',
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

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.time,
    required this.selected,
    required this.onTap,
  });

  final String time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.buttonSmall);

    return Semantics(
      button: true,
      selected: selected,
      label: 'Время $time',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primary : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 34,
            child: Center(
              child: Text(
                time,
                style: (selected ? SabtText.captionStrong : SabtText.caption)
                    .copyWith(
                      color: selected ? c.onPrimary : c.textSecondary,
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
