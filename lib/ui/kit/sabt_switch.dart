import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt_lite/app/theme/sabt_dimens.dart';
import 'package:sabt_lite/app/theme/theme_context.dart';

/// Переключатель Sabt Lite (46×28, плавный сдвиг бегунка, зона нажатия ≥ 44).
class SabtSwitch extends StatelessWidget {
  const SabtSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String semanticLabel;

  static const _width = 46.0;
  static const _height = 28.0;
  static const _knob = 22.0;
  static const _duration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    void toggle() {
      HapticFeedback.selectionClick();
      onChanged(!value);
    }

    return Semantics(
      toggled: value,
      label: semanticLabel,
      onTap: toggle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: SizedBox(
          width: _width,
          height: SabtSize.minTouch,
          child: Center(
            child: AnimatedContainer(
              duration: _duration,
              curve: Curves.easeOutCubic,
              width: _width,
              height: _height,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value ? c.primary : c.controlTrack,
                borderRadius: BorderRadius.circular(_height / 2),
              ),
              child: AnimatedAlign(
                duration: _duration,
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: _knob,
                  height: _knob,
                  decoration: BoxDecoration(
                    color: c.onPrimary,
                    shape: BoxShape.circle,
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
