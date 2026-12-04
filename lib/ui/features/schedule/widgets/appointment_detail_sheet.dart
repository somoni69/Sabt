import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/formatters.dart';
import 'package:sabt_lite/domain/models/appointment.dart';
import 'package:sabt_lite/ui/features/studio/studio_view_model.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Открывает шторку деталей записи со сменой статуса в 1 касание и удалением в БД.
Future<void> showAppointmentDetailSheet(
  BuildContext context, {
  required StudioViewModel viewModel,
  required String appointmentId,
}) {
  return showSabtSheet<void>(
    context,
    builder: (_) => _AppointmentDetailContent(
      parentContext: context,
      viewModel: viewModel,
      appointmentId: appointmentId,
    ),
  );
}

class _AppointmentDetailContent extends StatefulWidget {
  const _AppointmentDetailContent({
    required this.parentContext,
    required this.viewModel,
    required this.appointmentId,
  });

  final BuildContext parentContext;
  final StudioViewModel viewModel;
  final String appointmentId;

  @override
  State<_AppointmentDetailContent> createState() =>
      _AppointmentDetailContentState();
}

class _AppointmentDetailContentState extends State<_AppointmentDetailContent> {
  bool _busy = false;
  String? _error;

  Future<void> _setStatus(AppointmentStatus status) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.viewModel.updateAppointmentStatus(
        widget.appointmentId,
        status,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (widget.parentContext.mounted) {
        SabtToast.show(
          widget.parentContext,
          'Статус обновлён: ${status.label}',
        );
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.viewModel.deleteAppointment(widget.appointmentId);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (widget.parentContext.mounted) {
        SabtToast.show(widget.parentContext, 'Запись удалена');
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appt = widget.viewModel.findAppointmentById(widget.appointmentId);
    if (appt == null) {
      return const SabtSheet(title: 'Детали записи', child: SizedBox.shrink());
    }

    final c = context.colors;

    return SabtSheet(
      title: 'Детали записи',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Container(
                  width: SabtSize.avatar,
                  height: SabtSize.avatar,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.primaryTint,
                    borderRadius: BorderRadius.circular(SabtRadius.button),
                  ),
                  child: Text(
                    clientInitials(appt.clientName),
                    style: SabtText.bodyStrong.copyWith(color: c.onPrimaryTint),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appt.clientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.bodyStrong.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appt.phone.isNotEmpty
                            ? appt.phone
                            : 'Без номера телефона',
                        style: SabtText.footnote.copyWith(
                          color: c.textTertiary,
                          fontFeatures: SabtText.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                if (appt.phone.isNotEmpty)
                  SabtIconButton(
                    tooltip: 'Скопировать номер',
                    icon: AppIcons.copy,
                    iconSize: 18,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: appt.phone));
                      if (!widget.parentContext.mounted) return;
                      SabtToast.show(
                        widget.parentContext,
                        'Скопировано: ${appt.phone}',
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: SabtSpace.l),
          Row(
            children: [
              Expanded(
                child: _InfoTile(label: 'Услуга', value: appt.serviceName),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  label: 'Время и сумма',
                  value: '${appt.time} · ${formatTjs(appt.priceTjs)}',
                  tabular: true,
                ),
              ),
            ],
          ),
          if (appt.note.isNotEmpty) ...[
            const SizedBox(height: SabtSpace.l),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(SabtRadius.tile),
              ),
              child: Text(
                'Комментарий: ${appt.note}',
                style: SabtText.footnote.copyWith(color: c.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: SabtSpace.l),
          Text(
            'Статус записи (в 1 касание)',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: AppointmentStatus.selectable.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 44,
            ),
            itemBuilder: (context, index) {
              final status = AppointmentStatus.selectable[index];
              final selected = appt.status == status;
              final palette = status.palette(c);

              return _StatusOptionButton(
                label: status.label,
                dotColor: palette.accent,
                selected: selected,
                enabled: !_busy,
                onTap: () {
                  HapticFeedback.selectionClick();
                  _setStatus(status);
                },
              );
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: SabtSpace.m),
            Text(
              _error!,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ],
          const SizedBox(height: SabtSpace.l),
          SabtButton(
            label: 'Удалить запись',
            variant: SabtButtonVariant.dangerTint,
            size: SabtButtonSize.medium,
            expand: true,
            loading: _busy,
            onPressed: _delete,
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.button),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SabtText.microMedium.copyWith(color: c.textTertiary),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SabtText.calloutStrong.copyWith(
              color: c.textPrimary,
              fontFeatures: tabular ? SabtText.tabular : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusOptionButton extends StatelessWidget {
  const _StatusOptionButton({
    required this.label,
    required this.dotColor,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Color dotColor;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.tile);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primaryTint : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
