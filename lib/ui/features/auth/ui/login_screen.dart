import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/register_screen.dart';
import 'package:sabt_lite/ui/features/auth/ui/sms_reset_screen.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Экран входа в существующий аккаунт Sabt + переходы на SMS-регистрацию и восстановление.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showPassword = false;
  bool _submitting = false;
  String? _phoneError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final e164 = TjPhone.e164(_phoneController.text);
    final password = _passwordController.text;

    String? phoneErr;
    String? passErr;
    if (e164 == null) {
      phoneErr = 'Введите 9 цифр номера после +992';
    }
    if (password.length < 6) {
      passErr = 'Введите пароль (минимум 6 символов)';
    }
    if (phoneErr != null || passErr != null) {
      setState(() {
        _phoneError = phoneErr;
        _passwordError = passErr;
        _formError = null;
      });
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
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              SabtSpace.xl,
              40,
              SabtSpace.xl,
              SabtSpace.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AutofillGroup(
                  child: ListenableBuilder(
                    listenable: widget.authController,
                    builder: (context, _) {
                      final lockout = widget.authController.lockout;
                      final currentPhone = TjPhone.e164(_phoneController.text);
                      final isLocked =
                          lockout != null &&
                          currentPhone != null &&
                          lockout.phone == currentPhone;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: SabtLogo(height: 34),
                          ),
                          const SizedBox(height: SabtSpace.xl),
                          Semantics(
                            header: true,
                            child: Text(
                              'Вход в личный кабинет',
                              style: SabtText.title1.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: SabtSpace.xl),
                          SabtPhoneField(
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
                          const SizedBox(height: SabtSpace.m),
                          Text(
                            'Пароль',
                            style: SabtText.footnoteMedium.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passwordController,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) {
                              if (!isLocked && !_submitting) _submit();
                            },
                            onChanged: (_) {
                              if (_passwordError != null ||
                                  _formError != null) {
                                setState(() {
                                  _passwordError = null;
                                  _formError = null;
                                });
                              }
                            },
                            style: SabtText.input.copyWith(
                              color: c.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Введите пароль',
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
                          if (_formError != null) ...[
                            const SizedBox(height: SabtSpace.m),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: c.dangerBg,
                                borderRadius: BorderRadius.circular(
                                  SabtRadius.button,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    AppIcons.warning,
                                    size: 18,
                                    color: c.dangerAccent,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _formError!,
                                      style: SabtText.footnoteMedium.copyWith(
                                        color: c.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: SabtSpace.xxl),
                          SabtButton(
                            label: isLocked
                                ? 'Повторите через ${lockout.formatted}'
                                : 'Войти',
                            expand: true,
                            loading: _submitting,
                            onPressed: isLocked ? null : _submit,
                          ),
                          const SizedBox(height: SabtSpace.m),
                          SabtButton(
                            label: 'Регистрация по номеру',
                            variant: SabtButtonVariant.tint,
                            expand: true,
                            onPressed: _submitting
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => RegisterScreen(
                                          authController: widget.authController,
                                        ),
                                      ),
                                    );
                                  },
                          ),
                          const SizedBox(height: SabtSpace.s),
                          SabtButton(
                            label: 'Забыли пароль',
                            variant: SabtButtonVariant.text,
                            expand: true,
                            onPressed: _submitting
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => SmsResetScreen(
                                          authController: widget.authController,
                                          initialLocalPhone:
                                              _phoneController.text,
                                        ),
                                      ),
                                    );
                                  },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
