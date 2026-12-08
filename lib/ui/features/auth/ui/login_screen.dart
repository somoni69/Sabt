import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/auth/ui/register_screen.dart';
import 'package:sabt/ui/features/auth/ui/sms_reset_screen.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_auth_shell.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Экран входа в личный кабинет Sabt (Вариант A: фирменная шапка + белый лист).
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authController,
    this.animateFromLaunch = false,
  });

  final AuthController authController;

  /// При первом запуске проигрывает полную хореографию шапки, подъёма листа и каскада полей.
  final bool animateFromLaunch;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _shakeController;
  bool _didStartEntrance = false;

  bool _showPassword = false;
  bool _submitting = false;
  String? _phoneError;
  String? _passwordError;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: widget.animateFromLaunch
          ? const Duration(milliseconds: 620)
          : const Duration(milliseconds: 380),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartEntrance) {
      _didStartEntrance = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _entranceController.value = 1.0;
      } else {
        _entranceController.forward();
      }
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _shakeController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _triggerErrorFeedback() {
    HapticFeedback.lightImpact();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _shakeController.forward(from: 0);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final e164 = TjPhone.e164(_phoneController.text);
    final password = _passwordController.text;

    final l10n = context.l10n;
    String? phoneErr;
    String? passErr;
    if (e164 == null) {
      phoneErr = l10n.errPhone9Digits;
    }
    if (password.length < 6) {
      passErr = l10n.errPasswordMin6;
    }
    if (phoneErr != null || passErr != null) {
      setState(() {
        _phoneError = phoneErr;
        _passwordError = passErr;
        _formError = null;
      });
      _triggerErrorFeedback();
      return;
    }

    setState(() {
      _submitting = true;
      _phoneError = null;
      _passwordError = null;
      _formError = null;
    });

    try {
      await widget.authController.loginByPassword(
        phone: e164!,
        password: password,
      );
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _phoneError = error.fieldError('phone');
        _passwordError = error.fieldError('password');
        _formError = (_phoneError == null && _passwordError == null)
            ? error.message
            : null;
      });
      _triggerErrorFeedback();
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _openRegister() {
    if (_submitting) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(authController: widget.authController),
      ),
    );
  }

  void _openReset() {
    if (_submitting) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SmsResetScreen(
          authController: widget.authController,
          initialLocalPhone: _phoneController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final fromLaunch = widget.animateFromLaunch;
    final slideDistance = fromLaunch ? 14.0 : 10.0;

    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final lockout = widget.authController.lockout;
        final currentPhone = TjPhone.e164(_phoneController.text);
        final isLocked =
            lockout != null &&
            currentPhone != null &&
            lockout.phone == currentPhone;

        return SabtAuthShell(
          sheetAnimation: fromLaunch ? _entranceController : null,
          header: Padding(
            padding: const EdgeInsets.only(
              top: SabtSpace.l,
              bottom: SabtSpace.xs,
            ),
            child: Column(
              children: [
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _entranceController,
                    child: const SabtLogo(height: 36, onDark: true),
                    builder: (context, child) {
                      final raw = (_entranceController.value / 0.42).clamp(
                        0.0,
                        1.0,
                      );
                      final t = _easeOut.transform(raw);
                      final scale = 0.95 + 0.05 * t;
                      return Opacity(
                        opacity: t,
                        child: Transform.scale(scale: scale, child: child),
                      );
                    },
                  ),
                ),
                const SizedBox(height: SabtSpace.l),
                SabtAuthReveal(
                  animation: _entranceController,
                  begin: fromLaunch ? 0.12 : 0.05,
                  end: fromLaunch ? 0.56 : 0.55,
                  offsetY: 10,
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.loginTitle,
                      textAlign: TextAlign.center,
                      style: SabtText.title1.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SabtAuthShake(
                  controller: _shakeController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SabtAuthReveal(
                        animation: _entranceController,
                        begin: fromLaunch ? 0.24 : 0.12,
                        end: fromLaunch ? 0.68 : 0.68,
                        offsetY: slideDistance,
                        child: SabtPhoneField(
                          controller: _phoneController,
                          errorText: _phoneError,
                          onChanged: (_) {
                            if (_phoneError != null || _formError != null) {
                              setState(() {
                                _phoneError = null;
                                _formError = null;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: SabtSpace.l),
                      SabtAuthReveal(
                        animation: _entranceController,
                        begin: fromLaunch ? 0.32 : 0.22,
                        end: fromLaunch ? 0.78 : 0.78,
                        offsetY: slideDistance,
                        child: SabtAuthPasswordField(
                          controller: _passwordController,
                          obscureText: !_showPassword,
                          errorText: _passwordError,
                          autofillHints: const [AutofillHints.password],
                          onToggleVisibility: () =>
                              setState(() => _showPassword = !_showPassword),
                          onSubmitted: (_) {
                            if (!isLocked && !_submitting) _submit();
                          },
                          onChanged: (_) {
                            if (_passwordError != null || _formError != null) {
                              setState(() {
                                _passwordError = null;
                                _formError = null;
                              });
                            }
                          },
                          labelTrailing: Semantics(
                            button: true,
                            label: l10n.forgotPassword,
                            child: InkWell(
                              onTap: _submitting ? null : _openReset,
                              borderRadius: BorderRadius.circular(
                                SabtRadius.badge,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  l10n.forgotPassword,
                                  style: SabtText.captionStrong.copyWith(
                                    color: _submitting
                                        ? c.textDisabled
                                        : c.primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SabtAuthErrorBanner(message: _formError),
                const SizedBox(height: SabtSpace.xl),
                SabtAuthReveal(
                  animation: _entranceController,
                  begin: fromLaunch ? 0.42 : 0.32,
                  end: fromLaunch ? 0.88 : 0.88,
                  offsetY: slideDistance,
                  child: SabtButton(
                    label: isLocked
                        ? l10n.retryAfterLabel(lockout.formatted)
                        : l10n.loginButton,
                    expand: true,
                    loading: _submitting,
                    onPressed: isLocked ? null : _submit,
                  ),
                ),
              ],
            ),
          ),
          footer: SabtAuthReveal(
            animation: _entranceController,
            begin: fromLaunch ? 0.52 : 0.42,
            end: 1.0,
            offsetY: slideDistance,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(height: 1, color: c.divider),
                const SizedBox(height: SabtSpace.l),
                Text(
                  l10n.noAccountPrompt,
                  textAlign: TextAlign.center,
                  style: SabtText.footnote.copyWith(color: c.textTertiary),
                ),
                const SizedBox(height: 10),
                SabtButton(
                  label: l10n.createAccountByPhone,
                  variant: SabtButtonVariant.tint,
                  expand: true,
                  onPressed: _submitting ? null : _openRegister,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
