import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/core/network/api_error.dart';
import 'package:sabt/core/utils/tj_phone.dart';
import 'package:sabt/ui/features/auth/auth_controller.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_auth_shell.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt/ui/features/auth/ui/widgets/sabt_pin_input.dart';
import 'package:sabt/ui/features/profile/ui/widgets/privacy_policy_sheet.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Простая 2-шаговая регистрация с подтверждением номера по SMS (Вариант A).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  late final AnimationController _shakeController;

  int _step = 1;
  bool _loading = false;
  String? _error;
  String? _nameError;
  String? _companyError;
  String? _phoneError;

  Timer? _resendTimer;
  int _countdown = 0;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _shakeController.dispose();
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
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
    final name = _nameController.text.trim();
    final company = _companyController.text.trim();
    final e164 = TjPhone.e164(_phoneController.text);

    final l10n = context.l10n;
    String? nErr;
    String? cErr;
    String? pErr;
    if (name.isEmpty) nErr = l10n.errEnterName;
    if (company.isEmpty) cErr = l10n.errEnterCompany;
    if (e164 == null) pErr = l10n.errPhone9Digits;

    if (nErr != null || cErr != null || pErr != null) {
      setState(() {
        _nameError = nErr;
        _companyError = cErr;
        _phoneError = pErr;
        _error = null;
      });
      _triggerErrorFeedback();
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _nameError = null;
      _companyError = null;
      _phoneError = null;
    });

    try {
      await widget.authController.sendRegisterOtp(phone: e164!);
      if (!mounted) return;
      _otpController.clear();
      setState(() => _step = 2);
      _startCountdown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocus.requestFocus();
      });
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _phoneError = err.fieldError('phone');
        _error = _phoneError == null ? err.message : null;
      });
      _triggerErrorFeedback();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmOtp(String code) async {
    if (code.length < 4 || _loading) return;
    final e164 = TjPhone.e164(_phoneController.text);
    if (e164 == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.authController.completeSimpleRegistration(
        name: _nameController.text,
        phone: e164,
        otp: code,
        companyName: _companyController.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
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
          title: _step == 1 ? l10n.registerTitle : l10n.smsCodeTitle,
          subtitle: _step == 1 ? l10n.registerSubtitle : l10n.smsCodeSubtitle,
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
              ? _buildDetailsBody(c, l10n)
              : _buildOtpBody(c, l10n, prettyPhone),
        ),
        footer: AnimatedSwitcher(
          duration: switchDuration,
          switchInCurve: _easeOut,
          child: _step == 1
              ? _buildDetailsFooter(c, l10n)
              : _buildOtpFooter(c, l10n),
        ),
      ),
    );
  }

  Widget _buildDetailsBody(SabtColors c, AppStrings l10n) {
    return SabtAuthShake(
      key: const ValueKey('register-step-1-body'),
      controller: _shakeController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.yourNameLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.yourNameHint,
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: SabtSpace.m),
          Text(
            l10n.companyNameLabel,
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _companyController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_companyError != null) setState(() => _companyError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.companyNameHint,
              errorText: _companyError,
            ),
          ),
          const SizedBox(height: SabtSpace.m),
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
        ],
      ),
    );
  }

  Widget _buildDetailsFooter(SabtColors c, AppStrings l10n) {
    return Column(
      key: const ValueKey('register-step-1-footer'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtButton(
          label: l10n.getSmsCodeButton,
          expand: true,
          loading: _loading,
          onPressed: _sendOtp,
        ),
        const SizedBox(height: SabtSpace.m),
        Center(
          child: InkWell(
            onTap: () => showPrivacyPolicySheet(context),
            borderRadius: BorderRadius.circular(SabtRadius.buttonSmall),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text.rich(
                TextSpan(
                  text: l10n.registerPrivacyPrefix,
                  style: SabtText.caption.copyWith(color: c.textTertiary),
                  children: [
                    TextSpan(
                      text: l10n.privacyPolicyLink,
                      style: SabtText.captionStrong.copyWith(
                        color: c.primaryText,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpBody(SabtColors c, AppStrings l10n, String prettyPhone) {
    return Column(
      key: const ValueKey('register-step-2-body'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtAuthPhoneChip(
          prettyPhone: prettyPhone,
          onEdit: _loading ? null : _goBackToStep1,
        ),
        const SizedBox(height: SabtSpace.xl),
        SabtAuthShake(
          controller: _shakeController,
          child: SabtPinInput(
            controller: _otpController,
            focusNode: _otpFocus,
            isVerifying: _loading,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onCompleted: _confirmOtp,
          ),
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
            l10n.registerOtpInfo,
            style: SabtText.footnote.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpFooter(SabtColors c, AppStrings l10n) {
    return Column(
      key: const ValueKey('register-step-2-footer'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SabtButton(
          label: l10n.confirmAndLogin,
          expand: true,
          loading: _loading,
          onPressed: () => _confirmOtp(_otpController.text),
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
