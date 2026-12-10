import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/utils/formatters.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/domain/models/user_profile.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/profile/ui/widgets/change_password_sheet.dart';
import 'package:sabt/ui/features/profile/ui/widgets/delete_account_sheet.dart';
import 'package:sabt/ui/features/profile/ui/widgets/edit_profile_sheet.dart';
import 'package:sabt/ui/features/profile/ui/widgets/privacy_policy_sheet.dart';
import 'package:sabt/ui/kit/kit.dart';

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
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        return SabtSheet(
          title: l10n.logoutConfirmTitle,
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
                  label: l10n.logoutTooltip,
                  variant: SabtButtonVariant.danger,
                  onPressed: () => Navigator.of(sheetCtx).pop(true),
                ),
              ),
            ],
          ),
          child: Text(
            l10n.logoutConfirmBody,
            style: SabtText.footnote.copyWith(
              color: sheetCtx.colors.textSecondary,
            ),
          ),
        );
      },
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
    final l10n = context.l10n;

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
          l10n.profileTitle,
          style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: SabtSpace.m),
            child: Center(
              child: SabtIconButton(
                tooltip: l10n.logoutTooltip,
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
                    label: l10n.editProfileButton,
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
                    label: l10n.changePasswordButton,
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
                  if (user?.isSuperAdmin == true) ...[
                    const SizedBox(height: 10),
                    SabtButton(
                      label: l10n.deleteAccountButton,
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
                  const SizedBox(height: SabtSpace.s),
                  Center(
                    child: InkWell(
                      onTap: () => showPrivacyPolicySheet(context),
                      borderRadius: BorderRadius.circular(
                        SabtRadius.buttonSmall,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: SabtSize.minTouch,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.securitySafe,
                                size: 14,
                                color: c.primaryText,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.privacyPolicyTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SabtText.captionStrong.copyWith(
                                    color: c.primaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
        : context.l10n.sabtUserFallback;
    final phone = user == null
        ? '—'
        : (TjPhone.pretty(user!.phone).isNotEmpty
              ? TjPhone.pretty(user!.phone)
              : user!.phone);
    final avatarUrl = user?.avatar?.trim();

    final initials = Text(
      clientInitials(name),
      style: SabtText.sheetTitle.copyWith(color: c.primaryText),
    );

    return Container(
      padding: const EdgeInsets.all(SabtSpace.l),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: c.primaryTint,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: (avatarUrl != null && avatarUrl.isNotEmpty)
                ? Image.network(
                    avatarUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    // Декодируем под размер кружка (×2 запас по ширине),
                    // а не в полном разрешении фото.
                    cacheWidth:
                        (56 * MediaQuery.devicePixelRatioOf(context) * 2)
                            .round(),
                    errorBuilder: (_, _, _) => initials,
                  )
                : initials,
          ),
          const SizedBox(width: SabtSpace.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.sheetTitle.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  phone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SabtText.footnote.copyWith(
                    color: c.textTertiary,
                    fontFeatures: SabtText.tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
