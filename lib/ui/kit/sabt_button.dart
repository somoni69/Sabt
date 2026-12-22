import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/theme/sabt_colors.dart';
import 'package:sabt/app/theme/sabt_dimens.dart';
import 'package:sabt/app/theme/sabt_typography.dart';
import 'package:sabt/app/theme/theme_context.dart';

enum SabtButtonVariant { primary, secondary, tint, text, danger, dangerTint }

enum SabtButtonSize {
  small(SabtSize.buttonSmall, SabtRadius.buttonSmall),
  regular(SabtSize.button, SabtRadius.button);

  const SabtButtonSize(this.height, this.radius);

  final double height;
  final double radius;
}

/// Основная кнопка Sabt с поддержкой состояния загрузки и вариантов стиля.
class SabtButton extends StatelessWidget {
  const SabtButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SabtButtonVariant.primary,
    this.size = SabtButtonSize.regular,
    this.icon,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SabtButtonVariant variant;
  final SabtButtonSize size;
  final IconData? icon;
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, pressed) = _palette(c);

    final textStyle = switch (size) {
      SabtButtonSize.small => SabtText.footnoteStrong,
      SabtButtonSize.regular => SabtText.bodyStrong,
    };

    final disabledBg = switch (variant) {
      SabtButtonVariant.primary => c.primaryDisabled,
      SabtButtonVariant.text => Colors.transparent,
      _ => c.surfaceAlt,
    };
    final disabledFg = variant == SabtButtonVariant.primary
        ? c.onPrimaryDisabled
        : c.textDisabled;

    final button = TextButton(
      onPressed: loading
          ? () {}
          : (onPressed == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  }),
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(SabtSize.minTouch, size.height),
        ),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: size == SabtButtonSize.small ? 12 : 18,
            vertical: size == SabtButtonSize.small ? 6 : 10,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(size.radius),
          ),
        ),
        side: WidgetStateProperty.resolveWith((states) {
          if (!states.contains(WidgetState.focused)) return BorderSide.none;
          final ring = variant == SabtButtonVariant.primary
              ? c.inverseBg
              : c.primary;
          return BorderSide(color: ring, width: 2);
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return disabledBg;
          if (states.contains(WidgetState.pressed)) return pressed;
          return bg;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? disabledFg : fg,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(textStyle),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: loading
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: size == SabtButtonSize.small ? 16 : 18),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }

  (Color, Color, Color) _palette(SabtColors c) => switch (variant) {
    SabtButtonVariant.primary => (c.primary, c.onPrimary, c.primaryPressed),
    SabtButtonVariant.secondary => (c.surfaceAlt, c.textPrimary, c.border),
    SabtButtonVariant.tint => (
      c.primaryTint,
      c.onPrimaryTint,
      c.primaryTintStrong,
    ),
    SabtButtonVariant.text => (
      Colors.transparent,
      c.primaryText,
      c.primaryTint,
    ),
    SabtButtonVariant.danger => (c.dangerAccent, c.onPrimary, c.danger),
    SabtButtonVariant.dangerTint => (
      c.dangerBg,
      c.danger,
      c.dangerAccent.withValues(alpha: 0.16),
    ),
  };
}

/// Тактильная squircle-кнопка-иконка 40×40 (зона нажатия ≥ 44×44 для доступности).
class SabtIconButton extends StatelessWidget {
  const SabtIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.child,
    this.color,
    this.backgroundColor,
    this.borderColor,
    this.size = SabtSize.iconButton,
    this.iconSize = 19,
  }) : assert(icon != null || child != null);

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? child;
  final Color? color;
  final Color? backgroundColor;
  final Color? borderColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = onPressed == null ? c.textDisabled : (color ?? c.textPrimary);
    final bg = backgroundColor ?? c.surface;
    final border = borderColor ?? c.border;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.6),
      side: BorderSide(color: border),
    );

    void handleTap() {
      HapticFeedback.selectionClick();
      onPressed!();
    }

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: size < SabtSize.minTouch ? SabtSize.minTouch : size,
          child: Center(
            child: Material(
              color: bg,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed == null ? null : handleTap,
                customBorder: shape,
                child: SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: IconTheme.merge(
                      data: IconThemeData(color: fg, size: iconSize),
                      child: child ?? Icon(icon),
                    ),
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
