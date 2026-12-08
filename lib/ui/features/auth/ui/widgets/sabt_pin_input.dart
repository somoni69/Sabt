import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/ui/kit/kit.dart';

/// 4-значный ввод SMS-кода с поддержкой системного автозаполнения (`oneTimeCode`).
class SabtPinInput extends StatelessWidget {
  const SabtPinInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onCompleted,
    this.isVerifying = false,
    this.autofocus = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;
  final bool isVerifying;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => focusNode.requestFocus(),
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 1,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                enabled: !isVerifying,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (value) {
                  onChanged(value);
                  if (value.length == 4) {
                    focusNode.unfocus();
                    onCompleted(value);
                  }
                },
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final value = controller.text;
              final reducedMotion = MediaQuery.disableAnimationsOf(context);
              return Row(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final isActive =
                              !isVerifying &&
                              focusNode.hasFocus &&
                              i == value.length;
                          final isFilled = i < value.length;

                          return AnimatedContainer(
                            duration: reducedMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            curve: const Cubic(0.23, 1, 0.32, 1),
                            height: 66,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isActive ? c.bg : c.surface,
                              borderRadius: BorderRadius.circular(
                                SabtRadius.card,
                              ),
                              border: Border.all(
                                color: isVerifying
                                    ? c.primary.withValues(alpha: 0.5)
                                    : isActive
                                    ? c.primary
                                    : isFilled
                                    ? c.primaryTintStrong
                                    : c.border,
                                width: (isVerifying || isActive) ? 1.6 : 1,
                              ),
                            ),
                            child: isVerifying && i == 3 && value.length == 4
                                ? SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.primary,
                                    ),
                                  )
                                : Text(
                                    isFilled ? value[i] : '',
                                    style: SabtText.title1.copyWith(
                                      color: c.textPrimary,
                                      fontFeatures: SabtText.tabular,
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
