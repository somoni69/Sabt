import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/utils/formatters.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/domain/models/user_profile.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/profile/ui/sessions_screen.dart';
import 'package:sabt_lite/ui/features/profile/ui/widgets/change_password_sheet.dart';
import 'package:sabt_lite/ui/features/profile/ui/widgets/delete_account_sheet.dart';
import 'package:sabt_lite/ui/features/profile/ui/widgets/edit_profile_sheet.dart';
import 'package:sabt_lite/ui/features/profile/ui/widgets/privacy_policy_sheet.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Экран «Профиль» в стиле Sabt 2026 Light (без AI/Instagram/чатов).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _confirmLogout() async {
    final confirmed = await showSabtSheet<bool>(
      context,
      builder: (sheetCtx) => SabtSheet(
        title: 'Выйти из аккаунта?',
        footer: Row(
          children: [
            Expanded(
              child: SabtButton(
                label: 'Отмена',
                variant: SabtButtonVariant.secondary,
                onPressed: () => Navigator.of(sheetCtx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SabtButton(
                label: 'Выйти',
                variant: SabtButtonVariant.danger,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
            ),
          ],
        ),
        child: Text(
          'Токен этого устройства будет отозван, и для входа снова потребуется номер и пароль.',
          style: SabtText.footnote.copyWith(
            color: sheetCtx.colors.textSecondary,
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    setState(() => _loggingOut = true);
    await widget.authController.logout();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
              tooltip: 'Назад',
              icon: AppIcons.chevronLeft,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        title: Text(
          'Профиль',
          style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: SabtSpace.m),
            child: Center(
              child: SabtIconButton(
                tooltip: 'Выйти',
                icon: AppIcons.logout,
                color: c.danger,
                backgroundColor: c.dangerBg,
                borderColor: c.dangerAccent.withValues(alpha: 0.22),
                onPressed: _loggingOut ? null : _confirmLogout,
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.authController,
        builder: (context, _) {
          final user = widget.authController.user;
          final isRefreshing = widget.authController.isRefreshingProfile;

          return RefreshIndicator(
            color: c.primary,
            onRefresh: () => widget.authController.refreshProfile(silent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                SabtSpace.screen,
                SabtSpace.m,
                SabtSpace.screen,
                SabtSpace.xxl + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                if (isRefreshing && user == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  _ProfileHeaderCard(user: user),
                  const SizedBox(height: SabtSpace.xxl),
                  SabtButton(
                    label: 'Изменить профиль',
                    expand: true,
                    onPressed: user == null
                        ? null
                        : () => showEditProfileSheet(
                            context,
                            authController: widget.authController,
                            profile: user,
                          ),
                  ),
                  const SizedBox(height: 10),
                  SabtButton(
                    label: 'Поменять пароль',
                    variant: SabtButtonVariant.tint,
                    icon: AppIcons.lock,
                    expand: true,
                    onPressed: user == null
                        ? null
                        : () => showChangePasswordSheet(
                            context,
                            authController: widget.authController,
                          ),
                  ),
                  const SizedBox(height: 10),
                  SabtButton(
                    label: 'Активные сессии',
                    variant: SabtButtonVariant.tint,
                    icon: AppIcons.devices,
                    expand: true,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SessionsScreen(
                            authController: widget.authController,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  SabtButton(
                    label: 'Выйти из аккаунта',
                    variant: SabtButtonVariant.secondary,
                    icon: AppIcons.logout,
                    expand: true,
                    loading: _loggingOut,
                    onPressed: _confirmLogout,
                  ),
                  if (user?.isSuperAdmin == true) ...[
                    const SizedBox(height: 10),
                    SabtButton(
                      label: 'Удалить аккаунт',
                      variant: SabtButtonVariant.dangerTint,
                      expand: true,
                      onPressed: () => showDeleteAccountSheet(
                        context,
                        authController: widget.authController,
                        phone: TjPhone.pretty(user!.phone).isNotEmpty
                            ? TjPhone.pretty(user.phone)
                            : user.phone,
                      ),
                    ),
                  ],
                  const SizedBox(height: SabtSpace.l),
                  SabtButton(
                    label: 'Политика конфиденциальности',
                    variant: SabtButtonVariant.text,
                    icon: AppIcons.securitySafe,
                    expand: true,
                    onPressed: () => showPrivacyPolicySheet(context),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'Sabt Lite · v1.0.0',
                      style: SabtText.caption.copyWith(color: c.textTertiary),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.user});

  final UserProfile? user;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()
        : 'Пользователь Sabt';
    final phone = user == null
        ? '—'
        : (TjPhone.pretty(user!.phone).isNotEmpty
              ? TjPhone.pretty(user!.phone)
              : user!.phone);
    final role = user?.role.displayLabel ?? '—';
    final companyName = user?.company.name.trim() ?? '';
    final specialty = user?.specialty.trim() ?? '';
    final avatarUrl = user?.avatar?.trim();

    final infoRows = <(String, String, bool)>[
      ('Телефон', phone, true),
      if (companyName.isNotEmpty) ('Компания', companyName, false),
      if (specialty.isNotEmpty) ('Специальность', specialty, false),
    ];

    final avatarShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(38),
      side: BorderSide(color: c.border),
    );

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SabtSpace.l,
              SabtSpace.xl,
              SabtSpace.l,
              SabtSpace.l,
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: ShapeDecoration(
                    color: c.primaryTint,
                    shape: avatarShape,
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: (avatarUrl != null && avatarUrl.isNotEmpty)
                      ? Image.network(
                          avatarUrl,
                          width: 68,
                          height: 68,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Text(
                            clientInitials(name),
                            style: SabtText.sheetTitle.copyWith(
                              color: c.onPrimaryTint,
                            ),
                          ),
                        )
                      : Text(
                          clientInitials(name),
                          style: SabtText.sheetTitle.copyWith(
                            color: c.onPrimaryTint,
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.primaryTint,
                    borderRadius: BorderRadius.circular(SabtRadius.chip),
                  ),
                  child: Text(
                    role,
                    style: SabtText.captionStrong.copyWith(
                      color: c.onPrimaryTint,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: c.divider),
          Container(
            color: c.bg,
            child: Column(
              children: [
                for (var i = 0; i < infoRows.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SabtSpace.l,
                      ),
                      child: Divider(height: 1, thickness: 1, color: c.divider),
                    ),
                  _ProfileInfoRow(
                    label: infoRows[i].$1,
                    value: infoRows[i].$2,
                    tabular: infoRows[i].$3,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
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

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SabtSpace.l,
        vertical: 12,
      ),
      child: Row(
        children: [
          Text(label, style: SabtText.footnote.copyWith(color: c.textTertiary)),
          const SizedBox(width: SabtSpace.m),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: SabtText.footnoteStrong.copyWith(
                color: c.textPrimary,
                fontFeatures: tabular ? SabtText.tabular : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
