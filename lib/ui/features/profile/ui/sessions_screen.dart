import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/ru_dates.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Экран «Активные сессии» (Sanctum-токены устройств аккаунта).
class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  List<SessionInfo>? _sessions;
  bool _loading = true;
  bool _terminatingOthers = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.authController.fetchSessions();
      if (!mounted) return;
      setState(() {
        _sessions = list;
        _loading = false;
      });
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.message;
        _loading = false;
      });
    }
  }

  Future<void> _terminateOne(SessionInfo session) async {
    try {
      await widget.authController.terminateSession(session.id);
      if (!mounted) return;
      setState(() {
        _sessions = _sessions?.where((s) => s.id != session.id).toList();
      });
      SabtToast.show(context, context.l10n.sessionTerminatedToast);
    } on ApiError catch (err) {
      if (!mounted) return;
      SabtToast.show(context, err.message);
    }
  }

  Future<void> _terminateOthers() async {
    setState(() => _terminatingOthers = true);
    try {
      await widget.authController.terminateOtherSessions();
      if (!mounted) return;
      setState(() {
        _sessions = _sessions?.where((s) => s.isCurrent).toList();
      });
      SabtToast.show(context, context.l10n.otherSessionsTerminatedToast);
    } on ApiError catch (err) {
      if (!mounted) return;
      SabtToast.show(context, err.message);
    } finally {
      if (mounted) setState(() => _terminatingOthers = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final sessions = _sessions ?? const <SessionInfo>[];
    final hasOtherSessions = sessions.any((s) => !s.isCurrent);

    return Scaffold(
      backgroundColor: c.groupedBg,
      appBar: AppBar(
        backgroundColor: c.groupedBg,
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
          l10n.activeSessionsTitle,
          style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
        ),
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: _load,
        child: _buildBody(c, l10n, sessions, hasOtherSessions),
      ),
    );
  }

  Widget _buildBody(
    SabtColors c,
    AppStrings l10n,
    List<SessionInfo> sessions,
    bool hasOtherSessions,
  ) {
    if (_loading) {
      return ListView(
        padding: const EdgeInsets.all(SabtSpace.screen),
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              height: 76,
              decoration: BoxDecoration(
                color: c.groupedCell,
                borderRadius: BorderRadius.circular(SabtRadius.card),
                border: Border.all(color: c.border),
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 14,
                          width: 160,
                          decoration: BoxDecoration(
                            color: c.surfaceAlt,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 11,
                          width: 110,
                          decoration: BoxDecoration(
                            color: c.surfaceAlt,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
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

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(SabtSpace.screen),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.groupedCell,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                const SabtIconBadge(
                  icon: AppIcons.refreshCircle,
                  tone: SabtIconTone.violet,
                  size: 46,
                ),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: SabtText.footnote.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: 14),
                SabtButton(
                  label: l10n.retry,
                  variant: SabtButtonVariant.tint,
                  size: SabtButtonSize.small,
                  onPressed: _load,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (sessions.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(SabtSpace.screen),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.groupedCell,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Text(
              l10n.noActiveSessions,
              textAlign: TextAlign.center,
              style: SabtText.footnote.copyWith(color: c.textTertiary),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        SabtSpace.screen,
        SabtSpace.s,
        SabtSpace.screen,
        SabtSpace.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (var i = 0; i < sessions.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _SessionTile(
            session: sessions[i],
            onTerminate: sessions[i].isCurrent
                ? null
                : () => _terminateOne(sessions[i]),
          ),
        ],
        if (hasOtherSessions) ...[
          const SizedBox(height: SabtSpace.l),
          SabtButton(
            label: l10n.terminateOtherSessionsButton,
            variant: SabtButtonVariant.dangerTint,
            expand: true,
            loading: _terminatingOthers,
            onPressed: _terminateOthers,
          ),
        ],
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, this.onTerminate});

  final SessionInfo session;
  final VoidCallback? onTerminate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final l10n = context.l10n;
    final isDesktop =
        session.platform == 'web' || session.platform == 'desktop';
    final timestamp = session.lastActiveAt ?? session.createdAt;
    final timeStr = timestamp == null
        ? null
        : '${RuDates.dayMonthShort(timestamp, lang: lang)}, '
              '${timestamp.hour.toString().padLeft(2, '0')}:'
              '${timestamp.minute.toString().padLeft(2, '0')}';

    final metaParts = [
      if (session.ipAddress != null && session.ipAddress!.isNotEmpty)
        session.ipAddress!,
      ?timeStr,
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.groupedCell,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(
          color: session.isCurrent ? c.primaryTintStrong : c.border,
        ),
      ),
      child: Row(
        children: [
          SabtIconBadge(
            icon: isDesktop ? AppIcons.monitor : AppIcons.mobile,
            tone: session.isCurrent ? SabtIconTone.violet : SabtIconTone.slate,
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        session.deviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SabtText.calloutStrong.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    if (session.isCurrent) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.successBg,
                          borderRadius: BorderRadius.circular(SabtRadius.badge),
                        ),
                        child: Text(
                          l10n.currentSessionBadge,
                          style: SabtText.micro.copyWith(color: c.success),
                        ),
                      ),
                    ],
                  ],
                ),
                if (metaParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    metaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SabtText.caption.copyWith(
                      color: c.textTertiary,
                      fontFeatures: SabtText.tabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onTerminate != null) ...[
            const SizedBox(width: 8),
            SabtIconButton(
              tooltip: l10n.terminateSessionTooltip,
              icon: AppIcons.logout,
              color: c.danger,
              backgroundColor: c.dangerBg,
              borderColor: c.dangerAccent.withValues(alpha: 0.22),
              onPressed: onTerminate,
            ),
          ],
        ],
      ),
    );
  }
}
