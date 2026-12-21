import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/domain/models/appointment.dart';
import 'package:sabt/ui/features/notifications/notifications_screen.dart';
import 'package:sabt/ui/features/schedule/widgets/appointment_card.dart';
import 'package:sabt/ui/features/schedule/widgets/appointment_detail_sheet.dart';
import 'package:sabt/ui/features/schedule/widgets/booking_sheet.dart';
import 'package:sabt/ui/features/schedule/widgets/day_strip.dart';
import 'package:sabt/ui/features/schedule/widgets/free_slot_card.dart';
import 'package:sabt/ui/features/schedule/widgets/sabt_calendar_sheet.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Вкладка 1: «Записи» — живые данные из БД Sabt, 14-дневный скролл и календарь.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.viewModel});

  final StudioViewModel viewModel;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  bool _calendarOpen = false;

  Future<void> _openCalendar() async {
    if (_calendarOpen) return;
    HapticFeedback.selectionClick();
    setState(() => _calendarOpen = true);
    final picked = await showSabtCalendarSheet(
      context,
      viewModel: widget.viewModel,
    );
    if (!mounted) return;
    setState(() => _calendarOpen = false);
    if (picked != null) {
      widget.viewModel.selectDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: ListenableSelector<Object>(
          listenable: widget.viewModel,
          selector: () => widget.viewModel.scheduleViewState,
          builder: (context, _, _) {
            final vm = widget.viewModel;
            final lang = context.lang;
            final day = vm.selectedDay;
            final dayLabel = day.labelFor(lang);
            final filteredAppts = vm.filteredAppointments;
            final freeSlots = vm.selectedDayFreeSlots;
            final filter = vm.statusFilter;
            final masters = vm.masters;
            final selectedMasterId = vm.selectedMaster?.id;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ScheduleHeader(
                  dayLabel: dayLabel,
                  studioName: vm.profile.name,
                  calendarOpen: _calendarOpen,
                  unreadNotifications: vm.unreadNotificationsCount,
                  onPickDate: _openCalendar,
                  onOpenNotifications: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsScreen(viewModel: vm),
                      ),
                    );
                  },
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: c.primary,
                    onRefresh: () => Future.wait([
                      vm.loadSelectedDay(),
                      vm.loadStripCounts(),
                      vm.loadUnreadNotificationsCount(),
                    ]),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(
                        bottom: 108 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        DayStrip(
                          days: vm.days,
                          selectedDayKey: vm.selectedDayKey,
                          hasAppointments: vm.hasAppointmentsOnDay,
                          isDayOff: vm.isWorkDayOff,
                          onSelectDay: vm.selectDay,
                          onActiveDayTap: _openCalendar,
                        ),
                        if (masters.length > 1) ...[
                          SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: SabtSpace.screen,
                              ),
                              itemCount: masters.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final m = masters[index];
                                return SabtChip(
                                  label: m.name.split(' ').first,
                                  count: vm.isSelectedDayLoaded
                                      ? m.appointments.length
                                      : null,
                                  selected: m.id == selectedMasterId,
                                  onTap: () => vm.selectMaster(m.id),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SabtSpace.screen,
                            ),
                            itemCount: ScheduleFilter.values.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final item = ScheduleFilter.values[index];
                              return SabtChip(
                                label: item.labelFor(lang),
                                count: vm.isSelectedDayLoaded
                                    ? vm.countForFilter(item)
                                    : null,
                                selected: filter == item,
                                onTap: () => vm.selectFilter(item),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SabtSpace.screen,
                          ),
                          child: _TimelineSection(
                            dayLabel: dayLabel,
                            isLoading: vm.isLoadingDay,
                            errorMessage: vm.dayError,
                            filter: filter,
                            appointments: filteredAppts,
                            freeSlots: freeSlots,
                            onRetry: vm.loadSelectedDay,
                            onAppointmentTap: (id) =>
                                showAppointmentDetailSheet(
                                  context,
                                  viewModel: vm,
                                  appointmentId: id,
                                ),
                            onFreeSlotTap: (slot) => showBookingSheet(
                              context,
                              viewModel: vm,
                              prefillTime: slot,
                            ),
                            onNewBooking: () =>
                                showBookingSheet(context, viewModel: vm),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ScheduleHeader extends StatelessWidget {
  const _ScheduleHeader({
    required this.dayLabel,
    required this.studioName,
    required this.calendarOpen,
    required this.unreadNotifications,
    required this.onPickDate,
    required this.onOpenNotifications,
  });

  final String dayLabel;
  final String studioName;
  final bool calendarOpen;
  final int unreadNotifications;
  final VoidCallback onPickDate;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SabtSpace.screen,
        SabtSpace.m,
        SabtSpace.m,
        10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: context.l10n.openCalendarSemantics(dayLabel),
              onTap: onPickDate,
              excludeSemantics: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onPickDate,
                  borderRadius: BorderRadius.circular(SabtRadius.tile),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                dayLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SabtText.title1.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            AnimatedRotation(
                              turns: calendarOpen ? 0.5 : 0.0,
                              duration: reducedMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              curve: const Cubic(0.23, 1, 0.32, 1),
                              child: Icon(
                                AppIcons.chevronDown,
                                size: 17,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (studioName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            studioName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SabtText.footnote.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: SabtSpace.s),
          _NotificationBellButton(
            unreadCount: unreadNotifications,
            onPressed: onOpenNotifications,
          ),
        ],
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasUnread = unreadCount > 0;
    const size = SabtSize.iconButton;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.56),
    );

    void handleTap() {
      HapticFeedback.selectionClick();
      onPressed();
    }

    final l10n = context.l10n;
    return Tooltip(
      message: l10n.notificationsTitle,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: l10n.notificationsTitle,
        value: hasUnread ? '$unreadCount' : null,
        onTap: handleTap,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: SabtSize.minTouch,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SabtIconBadge(
                  icon: hasUnread
                      ? AppIcons.notificationActive
                      : AppIcons.notification,
                  tone: SabtIconTone.violet,
                  size: size,
                  iconSize: 20,
                ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: handleTap,
                      customBorder: shape,
                      splashColor: Colors.white.withValues(alpha: 0.22),
                      highlightColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                if (hasUnread)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: IgnorePointer(
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 19),
                        height: 19,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC383A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: c.bg, width: 1.8),
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: SabtText.navBadge.copyWith(
                            color: c.onPrimary,
                            height: 1,
                          ),
                          textScaler: TextScaler.noScaling,
                        ),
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

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({
    required this.dayLabel,
    required this.isLoading,
    required this.errorMessage,
    required this.filter,
    required this.appointments,
    required this.freeSlots,
    required this.onRetry,
    required this.onAppointmentTap,
    required this.onFreeSlotTap,
    required this.onNewBooking,
  });

  final String dayLabel;
  final bool isLoading;
  final String? errorMessage;
  final ScheduleFilter filter;
  final List<Appointment> appointments;
  final List<String> freeSlots;
  final VoidCallback onRetry;
  final ValueChanged<String> onAppointmentTap;
  final ValueChanged<String> onFreeSlotTap;
  final VoidCallback onNewBooking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasContent = filter == ScheduleFilter.free
        ? freeSlots.isNotEmpty
        : appointments.isNotEmpty;

    if (isLoading && !hasContent) {
      return const _ScheduleSkeleton();
    }

    if (errorMessage != null && !hasContent) {
      return _EmptyCard(
        title: l10n.scheduleLoadFailed,
        subtitle: errorMessage!,
        actionLabel: l10n.retry,
        onAction: onRetry,
      );
    }

    if (filter == ScheduleFilter.free) {
      if (freeSlots.isEmpty) {
        return _EmptyCard(
          title: l10n.noFreeSlotsTitle,
          subtitle: l10n.noFreeSlotsSubtitle(dayLabel),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionLabel(l10n.freeSlotsHeader(freeSlots.length)),
          const SizedBox(height: 8),
          for (var i = 0; i < freeSlots.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            FreeSlotCard(
              time: freeSlots[i],
              subtitle: l10n.slotFree,
              onTap: () => onFreeSlotTap(freeSlots[i]),
            ),
          ],
        ],
      );
    }

    if (appointments.isEmpty) {
      return _EmptyCard(
        title: l10n.noAppointmentsTitle,
        subtitle: l10n.noAppointmentsSubtitle,
        actionLabel: l10n.newAppointmentCta,
        onAction: onNewBooking,
      );
    }

    final previewSlots = filter == ScheduleFilter.all
        ? freeSlots.take(2).toList()
        : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < appointments.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          AppointmentCard(
            appointment: appointments[i],
            onTap: () => onAppointmentTap(appointments[i].id),
          ),
        ],
        if (previewSlots.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionLabel(l10n.nearestFreeSlots),
          const SizedBox(height: 10),
          for (var i = 0; i < previewSlots.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            FreeSlotCard(
              time: previewSlots[i],
              subtitle: l10n.slotFree,
              onTap: () => onFreeSlotTap(previewSlots[i]),
            ),
          ],
        ],
      ],
    );
  }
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
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(42, 16),
                    const SizedBox(height: 6),
                    bar(34, 12),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [bar(120, 16), bar(56, 14)],
                      ),
                      const SizedBox(height: 8),
                      bar(150, 12),
                      const SizedBox(height: 10),
                      bar(86, 20),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Text(
      text.toUpperCase(),
      style: SabtText.captionStrong.copyWith(
        color: c.textTertiary,
        letterSpacing: 0.48,
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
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
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: SabtText.footnote.copyWith(color: c.textTertiary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            SabtButton(
              label: actionLabel!,
              size: SabtButtonSize.small,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
