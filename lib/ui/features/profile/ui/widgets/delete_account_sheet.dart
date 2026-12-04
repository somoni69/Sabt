import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_pin_input.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

Future<void> showDeleteAccountSheet(
  BuildContext context, {
  required AuthController authController,
  required String phone,
}) {
  return showSabtSheet<void>(
    context,
    builder: (_) =>
        _DeleteAccountSheetBody(authController: authController, phone: phone),
  );
}

class _DeleteAccountSheetBody extends StatefulWidget {
  const _DeleteAccountSheetBody({
    required this.authController,
    required this.phone,
  });

  final AuthController authController;
  final String phone;

  @override
  State<_DeleteAccountSheetBody> createState() =>
      _DeleteAccountSheetBodyState();
}

class _DeleteAccountSheetBodyState extends State<_DeleteAccountSheetBody> {
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  int _step = 1;
  bool _loading = false;
  String? _error;
  Timer? _timer;
  int _countdown = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _countdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        setState(() => _countdown = 0);
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  Future<void> _sendOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.authController.sendDeleteOtp();
      if (!mounted) return;
      _otpController.clear();
      setState(() => _step = 2);
      _startTimer();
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

  Future<void> _confirmDelete(String code) async {
    if (code.length < 4) {
      setState(() => _error = 'Введите 4-значный SMS-код');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.authController.deleteAccount(otp: code);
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

    if (_step == 1) {
      return SabtSheet(
        title: 'Удаление аккаунта',
        footer: SabtButton(
          label: 'Отправить SMS-код',
          variant: SabtButtonVariant.danger,
          expand: true,
          loading: _loading,
          onPressed: _sendOtp,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.dangerBg,
                borderRadius: BorderRadius.circular(SabtRadius.card),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.securitySafe, size: 20, color: c.dangerAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Это действие необратимо. Будет удалена компания, услуги, настройки и все записи.',
                      style: SabtText.footnoteMedium.copyWith(color: c.danger),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SabtSpace.l),
            Text(
              'SMS-код подтверждения придёт на привязанный номер:',
              style: SabtText.footnote.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(SabtRadius.input),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Icon(AppIcons.mobile, size: 18, color: c.textSecondary),
                  const SizedBox(width: 10),
                  Text(
                    widget.phone,
                    style: SabtText.bodyStrong.copyWith(
                      color: c.textPrimary,
                      fontFeatures: SabtText.tabular,
                    ),
                  ),
                ],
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

    return SabtSheet(
      title: 'Подтверждение удаления',
      footer: SabtButton(
        label: 'Удалить аккаунт навсегда',
        variant: SabtButtonVariant.danger,
        expand: true,
        loading: _loading,
        onPressed: () => _confirmDelete(_otpController.text),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Введите 4-значный код из SMS, отправленный на ${widget.phone}',
            style: SabtText.footnote.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: SabtSpace.l),
          SabtPinInput(
            controller: _otpController,
            focusNode: _otpFocus,
            isVerifying: _loading,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onCompleted: _confirmDelete,
          ),
          if (_error != null) ...[
            const SizedBox(height: SabtSpace.m),
            Text(
              _error!,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ],
          const SizedBox(height: SabtSpace.m),
          if (_countdown == 0)
            SabtButton(
              label: 'Отправить код ещё раз',
              variant: SabtButtonVariant.text,
              expand: true,
              onPressed: _loading ? null : _sendOtp,
            )
          else
            Center(
              child: Text(
                'Повторная отправка через $_countdown сек.',
                style: SabtText.footnote.copyWith(color: c.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}
