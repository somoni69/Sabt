import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt/core/utils/formatters.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Карточка записи в ленте: цветная полоса статуса слева, время, клиент, услуга и бейдж.
class AppointmentCard extends StatelessWidget {
  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
  });

  final Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final palette = appointment.status.palette(c);
    final statusLabel = appointment.status.labelFor(lang);
    final clientName = appointment.clientNameFor(lang);
    final serviceName = appointment.serviceNameFor(lang);
    final sourceLabel = appointment.sourceFor(lang);
    final radius = BorderRadius.circular(SabtRadius.card);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label:
          '${appointment.time}, $clientName, $serviceName, $statusLabel, ${formatTjs(appointment.priceTjs)}',
      onTap: handleTap,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: radius,
          border: Border.all(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: handleTap,
            borderRadius: radius,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: palette.accent),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 50,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appointment.time,
                                style: SabtText.bodyStrong.copyWith(
                                  color: c.textPrimary,
                                  fontFeatures: SabtText.tabular,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${appointment.durationMinutes} ${l10n.minUnit}',
                                style: SabtText.caption.copyWith(
                                  color: c.textTertiary,
                                  fontFeatures: SabtText.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    clientName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SabtText.bodyStrong.copyWith(
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatTjs(appointment.priceTjs),
                                  style: SabtText.calloutStrong.copyWith(
                                    color: c.textPrimary,
                                    fontFeatures: SabtText.tabular,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              serviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SabtText.footnote.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: _StatusBadge(
                                    label: statusLabel,
                                    palette: palette,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  sourceLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SabtText.microMedium.copyWith(
                                    color: c.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.palette});

  final String label;
  final StatusPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(SabtRadius.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SabtText.micro.copyWith(color: palette.text),
            ),
          ),
        ],
      ),
    );
  }
}
