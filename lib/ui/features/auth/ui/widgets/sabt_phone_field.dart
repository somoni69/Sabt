import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

/// Поле ввода таджикского номера `+992 | 123 45 67 89`.
class SabtPhoneField extends StatelessWidget {
  const SabtPhoneField({
    super.key,
    required this.controller,
    this.label = 'Номер телефона',
    this.errorText,
    this.readOnly = false,
    this.autofocus = false,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final bool readOnly;
  final bool autofocus;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          readOnly: readOnly,
          autofocus: autofocus,
          keyboardType: TextInputType.phone,
          textInputAction: textInputAction,
          autofillHints: readOnly
              ? null
              : const [AutofillHints.telephoneNumber],
          inputFormatters: [TjPhoneInputFormatter()],
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: SabtText.input.copyWith(
            color: readOnly ? c.textTertiary : c.textPrimary,
            fontFeatures: SabtText.tabular,
          ),
          decoration: InputDecoration(
            hintText: '123 45 67 89',
            errorText: errorText,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14, right: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '+992',
                    style: SabtText.input.copyWith(
                      color: c.textTertiary,
                      fontFeatures: SabtText.tabular,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 1, height: 22, color: c.border),
                ],
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minHeight: 24),
          ),
        ),
      ],
    );
  }
}
