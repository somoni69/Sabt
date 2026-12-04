import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_pin_input.dart';
import 'package:sabt_lite/ui/features/profile/ui/widgets/privacy_policy_sheet.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Простая 2-шаговая регистрация с подтверждением номера по SMS (без AI и анкет).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  int _step = 1;
  bool _loading = false;
  String? _error;
  String? _nameError;
  String? _companyError;
  String? _phoneError;

  Timer? _resendTimer;
  int _countdown = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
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

    String? nErr;
    String? cErr;
    String? pErr;
    if (name.isEmpty) nErr = 'Введите ваше имя';
    if (company.isEmpty) cErr = 'Введите название студии или бизнеса';
    if (e164 == null) pErr = 'Введите 9 цифр номера после +992';

    if (nErr != null || cErr != null || pErr != null) {
      setState(() {
        _nameError = nErr;
        _companyError = cErr;
        _phoneError = pErr;
        _error = null;
      });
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
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final prettyPhone = TjPhone.pretty(_phoneController.text);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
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
                onPressed: () {
                  if (_step == 2 && !_loading) {
                    setState(() {
                      _step = 1;
                      _error = null;
                    });
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              SabtSpace.xl,
              SabtSpace.s,
              SabtSpace.xl,
              SabtSpace.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _step == 1
                    ? _buildDetailsStep(c)
                    : _buildOtpStep(c, prettyPhone),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsStep(SabtColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Быстрая регистрация',
            style: SabtText.title1.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Шаг 1 из 2 · Подтвердим номер через SMS и сразу создадим кабинет.',
          style: SabtText.footnote.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: 24),
        Text(
          'Ваше имя',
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
            hintText: 'Например: Далер',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: SabtSpace.m),
        Text(
          'Название студии или бизнеса',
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
            hintText: 'Например: Барбершоп «Нур»',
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
        if (_error != null) ...[
          const SizedBox(height: SabtSpace.m),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: SabtSpace.xxl),
        SabtButton(
          label: 'Получить SMS-код',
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text.rich(
                TextSpan(
                  text: 'Регистрируясь, вы соглашаетесь с ',
                  style: SabtText.caption.copyWith(color: c.textTertiary),
                  children: [
                    TextSpan(
                      text: 'Политикой конфиденциальности',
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

  Widget _buildOtpStep(SabtColors c, String prettyPhone) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Код из SMS',
            style: SabtText.title1.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Шаг 2 из 2 · Отправили 4-значный код на номер',
          style: SabtText.footnote.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: 4),
        Text(
          prettyPhone,
          style: SabtText.bodyStrong.copyWith(
            color: c.textPrimary,
            fontFeatures: SabtText.tabular,
          ),
        ),
        const SizedBox(height: 28),
        SabtPinInput(
          controller: _otpController,
          focusNode: _otpFocus,
          isVerifying: _loading,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onCompleted: _confirmOtp,
        ),
        if (_error != null) ...[
          const SizedBox(height: SabtSpace.l),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: SabtSpace.l),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(SabtRadius.button),
            border: Border.all(color: c.border),
          ),
          child: Text(
            'После подтверждения мы сразу откроем кабинет, а пароль для повторных входов придёт в SMS.',
            style: SabtText.footnote.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: SabtSpace.xl),
        SabtButton(
          label: 'Подтвердить и войти',
          expand: true,
          loading: _loading,
          onPressed: () => _confirmOtp(_otpController.text),
        ),
        const SizedBox(height: SabtSpace.m),
        if (_countdown == 0)
          SabtButton(
            label: 'Отправить код ещё раз',
            variant: SabtButtonVariant.secondary,
            expand: true,
            onPressed: _loading ? null : _sendOtp,
          )
        else
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Повторная отправка через $_countdown сек.',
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.dangerBg,
        borderRadius: BorderRadius.circular(SabtRadius.button),
      ),
      child: Row(
        children: [
          Icon(AppIcons.warning, size: 18, color: c.dangerAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ),
        ],
      ),
    );
  }
}
