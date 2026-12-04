import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_pin_input.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Восстановление доступа через SMS: отправка OTP -> установка пароля -> автовход.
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

class _SmsResetScreenState extends State<SmsResetScreen> {
  late final TextEditingController _phoneController;
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpFocus = FocusNode();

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
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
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
    final e164 = TjPhone.e164(_phoneController.text);
    if (e164 == null) {
      setState(() {
        _phoneError = 'Введите 9 цифр номера после +992';
        _error = null;
      });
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
    if (code.length < 4) {
      setState(() => _error = 'Введите 4-значный код из SMS');
      return;
    }
    if (password.length < 8) {
      setState(() {
        _passwordError = 'Новый пароль должен содержать минимум 8 символов';
        _error = null;
      });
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
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Вход по SMS',
                              style: SabtText.title1.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Отправим SMS-код на номер вашего аккаунта Sabt, чтобы задать новый пароль и сразу войти.',
                            style: SabtText.footnote.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 24),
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
                            _ResetErrorBanner(message: _error!),
                          ],
                          const SizedBox(height: SabtSpace.xxl),
                          SabtButton(
                            label: 'Отправить SMS-код',
                            expand: true,
                            loading: _loading,
                            onPressed: _sendOtp,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Подтвердите код',
                              style: SabtText.title1.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Введите 4-значный код из SMS для номера $prettyPhone и новый пароль.',
                            style: SabtText.footnote.copyWith(
                              color: c.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SabtPinInput(
                            controller: _otpController,
                            focusNode: _otpFocus,
                            onChanged: (_) {
                              if (_error != null) setState(() => _error = null);
                            },
                            onCompleted: (_) {},
                          ),
                          const SizedBox(height: SabtSpace.l),
                          Text(
                            'Новый пароль',
                            style: SabtText.footnoteMedium.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passwordController,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _confirmReset(),
                            onChanged: (_) {
                              if (_passwordError != null || _error != null) {
                                setState(() {
                                  _passwordError = null;
                                  _error = null;
                                });
                              }
                            },
                            style: SabtText.input.copyWith(
                              color: c.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Минимум 8 символов',
                              errorText: _passwordError,
                              suffixIcon: IconButton(
                                tooltip: _showPassword
                                    ? 'Скрыть пароль'
                                    : 'Показать пароль',
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                                icon: Icon(
                                  _showPassword
                                      ? AppIcons.eyeSlash
                                      : AppIcons.eye,
                                  size: 20,
                                  color: c.textTertiary,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: SabtSpace.m),
                            _ResetErrorBanner(message: _error!),
                          ],
                          const SizedBox(height: SabtSpace.xl),
                          SabtButton(
                            label: 'Сохранить пароль и войти',
                            expand: true,
                            loading: _loading,
                            onPressed: _confirmReset,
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
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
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
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResetErrorBanner extends StatelessWidget {
  const _ResetErrorBanner({required this.message});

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
