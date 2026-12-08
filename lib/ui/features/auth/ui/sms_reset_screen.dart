import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_auth_shell.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_pin_input.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Восстановление доступа через SMS: отправка OTP -> установка пароля -> автовход (Вариант A).
class SmsResetScreen extends StatefulWidget {
  const SmsResetScreen({
    super.key,
    required this.authController,
    this.initialLocalPhone = '',
  });

  final AuthController authController;
  final String initialLocalPhone;

  @override
  State<SmsResetScreen> createState() => _SmsResetScreenState();
}

class _SmsResetScreenState extends State<SmsResetScreen>
    with SingleTickerProviderStateMixin {
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  late final TextEditingController _phoneController;
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpFocus = FocusNode();

  late final AnimationController _shakeController;

  int _step = 1;
  bool _loading = false;
  bool _showPassword = false;
  String? _phoneError;
  String? _passwordError;
  String? _error;

  Timer? _resendTimer;
  int _countdown = 0;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: TjPhone.formatLocal(widget.initialLocalPhone),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _shakeController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _triggerErrorFeedback() {
    HapticFeedback.lightImpact();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _shakeController.forward(from: 0);
    }
  }

  void _goBackToStep1() {
    if (_loading) return;
    setState(() {
      _step = 1;
      _error = null;
      _passwordError = null;
    });
  }

  void _handleBack() {
    if (_step == 2 && !_loading) {
      _goBackToStep1();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _countdown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        setState(() => _countdown = 0);
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();
    final e164 = TjPhone.e164(_phoneController.text);
    if (e164 == null) {
      setState(() {
        _phoneError = context.l10n.errPhone9Digits;
        _error = null;
      });
      _triggerErrorFeedback();
      return;
    }

    setState(() {
      _loading = true;
      _phoneError = null;
      _error = null;
    });

    try {
      await widget.authController.sendForgotPasswordOtp(phone: e164);
      if (!mounted) return;
      _otpController.clear();
      setState(() => _step = 2);
      _startCountdown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocus.requestFocus();
      });
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
      _triggerErrorFeedback();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReset() async {
    FocusScope.of(context).unfocus();
    final e164 = TjPhone.e164(_phoneController.text);
    final code = _otpController.text.trim();
    final password = _passwordController.text;

    if (e164 == null) return;
    final l10n = context.l10n;
    if (code.length < 4) {
      setState(() => _error = l10n.errEnter4DigitCode);
      _triggerErrorFeedback();
      return;
    }
    if (password.length < 8) {
      setState(() {
        _passwordError = l10n.errPasswordMin8;
        _error = null;
      });
      _triggerErrorFeedback();
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _passwordError = null;
    });

    try {
      await widget.authController.resetPasswordAndLogin(
        phone: e164,
        otp: code,
        newPassword: password,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _passwordError = err.fieldError('password');
        _error = _passwordError == null ? err.message : null;
      });
      _triggerErrorFeedback();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final prettyPhone = TjPhone.pretty(_phoneController.text);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == 2 && !_loading) {
          _goBackToStep1();
        }
      },
      child: SabtAuthShell(
        header: SabtAuthStepHeader(
          step: _step,
          totalSteps: 2,
          title: _step == 1 ? l10n.resetTitle : l10n.resetStep2Title,
          subtitle: _step == 1 ? l10n.resetSubtitle : l10n.resetStep2Subtitle,
          onBack: _handleBack,
        ),
        body: AnimatedSwitcher(
          duration: switchDuration,
          switchInCurve: _easeOut,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topCenter,
            children: [...previousChildren, ?currentChild],
          ),
          child: _step == 1
              ? _buildPhoneBody(c, l10n)
              : _buildConfirmBody(l10n, prettyPhone),
        ),
        footer: AnimatedSwitcher(
          duration: switchDuration,
          switchInCurve: _easeOut,
          child: _step == 1
              ? _buildPhoneFooter(l10n)
              : _buildConfirmFooter(c, l10n),
        ),
      ),
    );
  }

  Widget _buildPhoneBody(SabtColors c, AppStrings l10n) {
    return SabtAuthShake(
      key: const ValueKey('reset-step-1-body'),
      controller: _shakeController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SabtPhoneField(
            controller: _phoneController,
            errorText: _phoneError,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _sendOtp(),
            onChanged: (_) {
              if (_phoneError != null || _error != null) {
                setState(() {
                  _phoneError = null;
                  _error = null;
                });
              }
            },
          ),
          SabtAuthErrorBanner(message: _error),
          const SizedBox(height: SabtSpace.l),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.button),
              border: Border.all(color: c.border),
            ),
            child: Text(
              l10n.resetPhoneHint,
              style: SabtText.footnote.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneFooter(AppStrings l10n) {
    return SabtButton(
      key: const ValueKey('reset-step-1-footer'),
      label: l10n.sendSmsCodeButton,
      expand: true,
      loading: _loading,
      onPressed: _sendOtp,
    );
  }

  Widget _buildConfirmBody(AppStrings l10n, String prettyPhone) {
    return Column(
      key: const ValueKey('reset-step-2-body'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtAuthPhoneChip(
          prettyPhone: prettyPhone,
          onEdit: _loading ? null : _goBackToStep1,
        ),
        const SizedBox(height: SabtSpace.xl),
        SabtAuthShake(
          controller: _shakeController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SabtPinInput(
                controller: _otpController,
                focusNode: _otpFocus,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onCompleted: (_) {},
              ),
              const SizedBox(height: SabtSpace.l),
              SabtAuthPasswordField(
                controller: _passwordController,
                obscureText: !_showPassword,
                label: l10n.newPasswordLabel,
                hintText: l10n.errMin8Chars,
                errorText: _passwordError,
                autofillHints: const [AutofillHints.newPassword],
                onToggleVisibility: () =>
                    setState(() => _showPassword = !_showPassword),
                onSubmitted: (_) => _confirmReset(),
                onChanged: (_) {
                  if (_passwordError != null || _error != null) {
                    setState(() {
                      _passwordError = null;
                      _error = null;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        SabtAuthErrorBanner(message: _error),
      ],
    );
  }

  Widget _buildConfirmFooter(SabtColors c, AppStrings l10n) {
    return Column(
      key: const ValueKey('reset-step-2-footer'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtButton(
          label: l10n.savePasswordAndLogin,
          expand: true,
          loading: _loading,
          onPressed: _confirmReset,
        ),
        const SizedBox(height: SabtSpace.m),
        if (_countdown == 0)
          SabtButton(
            label: l10n.resendCodeButton,
            variant: SabtButtonVariant.secondary,
            expand: true,
            onPressed: _loading ? null : _sendOtp,
          )
        else
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                l10n.resendCountdown(_countdown),
                style: SabtText.footnote.copyWith(
                  color: c.textTertiary,
                  fontFeatures: SabtText.tabular,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
