import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/formatters.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/more/services_screen.dart';
import 'package:sabt/ui/features/more/widgets/language_sheet.dart';
import 'package:sabt/ui/features/more/widgets/weekly_revenue_chart.dart';
import 'package:sabt/ui/features/more/work_schedule_screen.dart';
import 'package:sabt/ui/features/profile/ui/profile_screen.dart';
import 'package:sabt/ui/features/studio/studio_view_model.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Вкладка 2: «Ещё» — реальные данные аккаунта, выручки, услуг и графика из БД Sabt.
class MoreScreen extends StatelessWidget {
  const MoreScreen({
    super.key,
    required this.viewModel,
    required this.authController,
  });

  final StudioViewModel viewModel;
  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;

    return ColoredBox(
      color: c.groupedBg,
      child: SafeArea(
        bottom: false,
        // Перестраиваемся только когда меняются данные, видимые на экране,
        // а не на каждое изменение ViewModel (загрузка дня, счётчики и т. п.).
        child: ListenableSelector<Object>(
          listenable: Listenable.merge([viewModel, authController]),
          selector: () => (
            authController.user,
            viewModel.profile.bookingPath,
            viewModel.profile.bookingUrl,
            viewModel.onlineBookingEnabled,
            viewModel.canEditSchedule,
            viewModel.isLoadingServices,
            viewModel.activeServicesCount,
            viewModel.services.length,
            viewModel.isLoadingSchedule,
            viewModel.workSchedule.length,
            viewModel.openDaysCount,
            viewModel.analyticsPeriod,
          ),
          builder: (context, _, _) {
            final profile = viewModel.profile;
            final user = authController.user;
            final onlineEnabled = viewModel.onlineBookingEnabled;

            final servicesSubtitle =
                viewModel.isLoadingServices && viewModel.services.isEmpty
                ? l10n.loading
                : l10n.activeServicesSummary(
                    viewModel.activeServicesCount,
                    viewModel.services.length,
                  );

            final scheduleSubtitle =
                viewModel.isLoadingSchedule && viewModel.workSchedule.isEmpty
                ? l10n.loading
                : formatWorkDaysCount(viewModel.openDaysCount, lang: lang);

            return RefreshIndicator(
              color: c.primary,
              onRefresh: () => Future.wait([
                authController.refreshProfile(silent: true),
                viewModel.loadWeeklyAnalytics(),
                viewModel.loadServices(),
                viewModel.loadWorkSchedule(),
              ]),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  SabtSpace.screen,
                  SabtSpace.m,
                  SabtSpace.screen,
                  108 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  _AccountCard(
                    user: user,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProfileScreen(authController: authController),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: SabtSpace.l),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    switchInCurve: const Cubic(0.23, 1, 0.32, 1),
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previousChildren, ?currentChild],
                    ),
                    child: _GroupHeader(
                      viewModel.analyticsPeriod.sectionTitleFor(lang),
                      key: ValueKey(
                        '${viewModel.analyticsPeriod.name}-${lang.code}',
                      ),
                    ),
                  ),
                  // График слушает только свои данные: выбор столбца или
                  // загрузка аналитики не перестраивают весь экран.
                  ListenableSelector<Object>(
                    listenable: viewModel,
                    selector: () => (
                      viewModel.weeklyRevenue,
                      viewModel.weekRevenueTotal,
                      viewModel.selectedChartIndex,
                      viewModel.analyticsPeriod,
                      viewModel.isLoadingAnalytics,
                      viewModel.analyticsError,
                    ),
                    builder: (context, _, _) => WeeklyRevenueChart(
                      points: viewModel.weeklyRevenue,
                      totalRevenue: viewModel.weekRevenueTotal,
                      maxRevenue: viewModel.maxDailyRevenue,
                      selectedIndex: viewModel.selectedChartIndex,
                      onSelectIndex: viewModel.selectChartIndex,
                      period: viewModel.analyticsPeriod,
                      onTogglePeriod: viewModel.toggleAnalyticsPeriod,
                      isLoading: viewModel.isLoadingAnalytics,
                      errorMessage: viewModel.analyticsError,
                      onRetry: viewModel.loadAnalytics,
                    ),
                  ),
                  if (profile.bookingPath.isNotEmpty ||
                      viewModel.canEditSchedule) ...[
                    const SizedBox(height: SabtSpace.l),
                    _GroupHeader(l10n.onlineBookingSection),
                    _GroupedCard(
                      children: [
                        if (profile.bookingPath.isNotEmpty)
                          _GroupedRow(
                            icon: AppIcons.link,
                            iconTone: SabtIconTone.indigo,
                            title: profile.bookingPath,
                            subtitle: l10n.tapToCopyLink,
                            trailing: Text(
                              l10n.copy,
                              style: SabtText.footnoteMedium.copyWith(
                                color: c.primaryText,
                              ),
                            ),
                            onTap: () async {
                              await Clipboard.setData(
                                ClipboardData(text: profile.bookingUrl),
                              );
                              if (!context.mounted) return;
                              SabtToast.show(
                                context,
                                context.l10n.copiedValue(profile.bookingUrl),
                              );
                            },
                          ),
                        if (viewModel.canEditSchedule)
                          _GroupedRow(
                            icon: AppIcons.onlineBooking,
                            iconTone: onlineEnabled
                                ? SabtIconTone.emerald
                                : SabtIconTone.slate,
                            title: l10n.acceptOnlineBookings,
                            subtitle: onlineEnabled
                                ? l10n.onlineBookingOpen
                                : l10n.onlineBookingPaused,
                            trailing: SabtSwitch(
                              value: onlineEnabled,
                              semanticLabel: l10n.acceptOnlineBookings,
                              onChanged: (next) async {
                                try {
                                  await viewModel.setOnlineBookingEnabled(next);
                                  if (!context.mounted) return;
                                  SabtToast.show(
                                    context,
                                    next
                                        ? context.l10n.onlineBookingEnabledToast
                                        : context.l10n.onlineBookingPausedToast,
                                  );
                                } on ApiError catch (err) {
                                  if (!context.mounted) return;
                                  SabtToast.show(context, err.message);
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: SabtSpace.l),
                  _GroupHeader(l10n.workSettingsSection),
                  _GroupedCard(
                    children: [
                      _GroupedRow(
                        icon: AppIcons.shop,
                        iconTone: SabtIconTone.violet,
                        title: l10n.servicesAndPrices,
                        subtitle: servicesSubtitle,
                        showChevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ServicesScreen(viewModel: viewModel),
                            ),
                          );
                        },
                      ),
                      _GroupedRow(
                        icon: AppIcons.clock,
                        iconTone: SabtIconTone.amber,
                        title: l10n.workScheduleTitle,
                        subtitle: scheduleSubtitle,
                        showChevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  WorkScheduleScreen(viewModel: viewModel),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: SabtSpace.l),
                  _GroupHeader(l10n.appSection),
                  _GroupedCard(
                    children: [
                      _GroupedRow(
                        icon: AppIcons.language,
                        iconTone: SabtIconTone.sky,
                        title: l10n.languageTitle,
                        subtitle: lang.nativeName,
                        showChevron: true,
                        onTap: () {
                          final localeController =
                              context.maybeLocaleController;
                          if (localeController != null) {
                            showLanguageSheet(
                              context,
                              controller: localeController,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user, required this.onTap});

  final UserProfile? user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final name = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : l10n.profileFallback;
    final phone = user == null
        ? l10n.accountSettingsFallback
        : (TjPhone.pretty(user!.phone).isNotEmpty
              ? TjPhone.pretty(user!.phone)
              : user!.phone);
    final subtitle = phone;
    final avatarUrl = user?.avatar?.trim();
    final avatarCachePx =
        (SabtSize.avatar * MediaQuery.devicePixelRatioOf(context)).round();
    final radius = BorderRadius.circular(SabtRadius.grouped);

    void handleTap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label: l10n.profileCardSemantics(name, subtitle),
      onTap: handleTap,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.groupedCell,
          borderRadius: radius,
          border: Border.all(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: handleTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: SabtSize.avatar,
                    height: SabtSize.avatar,
                    decoration: BoxDecoration(
                      color: c.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? Image.network(
                            avatarUrl,
                            width: SabtSize.avatar,
                            height: SabtSize.avatar,
                            // Декодируем фото под размер кружка (с запасом ×2 по
                            // ширине, чтобы не терять пропорции и чёткость при
                            // cover), а не в полном разрешении камеры.
                            cacheWidth: avatarCachePx * 2,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Text(
                              clientInitials(name),
                              style: SabtText.bodyStrong.copyWith(
                                color: c.onPrimaryTint,
                              ),
                            ),
                          )
                        : Text(
                            clientInitials(name),
                            style: SabtText.bodyStrong.copyWith(
                              color: c.onPrimaryTint,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SabtText.bodyStrong.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SabtText.caption.copyWith(
                            color: c.textTertiary,
                            fontFeatures: SabtText.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(AppIcons.chevronRight, size: 16, color: c.textTertiary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Semantics(
        header: true,
        child: Text(
          title.toUpperCase(),
          style: SabtText.captionStrong.copyWith(
            color: c.textTertiary,
            letterSpacing: 0.48,
          ),
        ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.grouped);

    return Container(
      decoration: BoxDecoration(
        color: c.groupedCell,
        borderRadius: radius,
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 56, right: 16),
                  child: Divider(height: 1, thickness: 1, color: c.divider),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _GroupedRow extends StatelessWidget {
  const _GroupedRow({
    required this.icon,
    required this.iconTone,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.showChevron = false,
    this.onTap,
  });

  final IconData icon;
  final SabtIconTone iconTone;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SabtIconBadge(icon: icon, tone: iconTone),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SabtText.bodyMedium.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SabtText.caption.copyWith(color: c.textTertiary),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            if (showChevron) ...[
              const SizedBox(width: 6),
              Icon(AppIcons.chevronRight, size: 16, color: c.textTertiary),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return content;

    return Semantics(
      button: true,
      label: '$title, $subtitle',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        child: content,
      ),
    );
  }
}
