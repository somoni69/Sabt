import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/kit/kit.dart';

Future<void> showChangePasswordSheet(
  BuildContext context, {
  required AuthController authController,
}) {
  return showSabtSheet<void>(
    context,
    builder: (_) => _ChangePasswordSheetBody(
      parentContext: context,
      authController: authController,
    ),
  );
}

class _ChangePasswordSheetBody extends StatefulWidget {
  const _ChangePasswordSheetBody({
    required this.parentContext,
    required this.authController,
  });

  final BuildContext parentContext;
  final AuthController authController;

  @override
  State<_ChangePasswordSheetBody> createState() =>
      _ChangePasswordSheetBodyState();
}

class _ChangePasswordSheetBodyState extends State<_ChangePasswordSheetBody> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _showPassword = false;
  bool _showConfirm = false;
  bool _saving = false;
  String? _passwordError;
  String? _confirmError;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final pass = _passwordController.text;
    final confirm = _confirmController.text;

    final l10n = context.l10n;
    String? pErr;
    String? cErr;
    if (pass.length < 8) pErr = l10n.errMin8Chars;
    if (confirm != pass) cErr = l10n.errPasswordsMismatch;

    if (pErr != null || cErr != null) {
      setState(() {
        _passwordError = pErr;
        _confirmError = cErr;
        _error = null;
      });
      return;
    }

    setState(() {
      _saving = true;
      _passwordError = null;
      _confirmError = null;
      _error = null;
    });

    try {
      await widget.authController.changePassword(
        password: pass,
        passwordConfirmation: confirm,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (widget.parentContext.mounted) {
        SabtToast.show(
          widget.parentContext,
          widget.parentContext.l10n.passwordUpdatedToast,
        );
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _passwordError = err.fieldError('password');
        _error = _passwordError == null ? err.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    return SabtSheet(
      title: l10n.changePasswordButton,
      footer: SabtButton(
        label: l10n.savePasswordButton,
        expand: true,
        loading: _saving,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.newPasswordLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _passwordController,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_passwordError != null) setState(() => _passwordError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.errMin8Chars,
              errorText: _passwordError,
              suffixIcon: IconButton(
                tooltip: _showPassword ? l10n.hidePassword : l10n.showPassword,
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword ? AppIcons.eyeSlash : AppIcons.eye,
                  size: 20,
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
          const SizedBox(height: SabtSpace.m),
          Text(
            l10n.confirmPasswordLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _confirmController,
            obscureText: !_showConfirm,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.repeatPasswordHint,
              errorText: _confirmError,
              suffixIcon: IconButton(
                tooltip: _showConfirm ? l10n.hidePassword : l10n.showPassword,
                onPressed: () => setState(() => _showConfirm = !_showConfirm),
                icon: Icon(
                  _showConfirm ? AppIcons.eyeSlash : AppIcons.eye,
                  size: 20,
                  color: c.textTertiary,
                ),
              ),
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
