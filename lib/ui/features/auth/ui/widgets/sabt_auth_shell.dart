import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Единый каркас авторизации Sabt (Вариант A):
/// чистая фирменная фиолетовая шапка `#574A9C` и заземлённый белый лист
/// (`borderRadius: 28`) на всю оставшуюся высоту экрана.
class SabtAuthShell extends StatelessWidget {
  const SabtAuthShell({
    super.key,
    required this.header,
    required this.body,
    this.footer,
    this.sheetAnimation,
    this.maxFormWidth = 460,
  });

  final Widget header;
  final Widget body;
  final Widget? footer;
  final Animation<double>? sheetAnimation;
  final double maxFormWidth;

  static const _drawerCurve = Cubic(0.32, 0.72, 0, 1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final sheetContent = Container(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                SabtSpace.xl,
                SabtSpace.xxl,
                SabtSpace.xl,
                SabtSpace.xl,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxFormWidth,
                    minHeight: math.max(
                      0.0,
                      constraints.maxHeight - SabtSpace.xxl - SabtSpace.xl,
                    ),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        body,
                        if (footer != null) ...[
                          const Spacer(),
                          const SizedBox(height: SabtSpace.xxl),
                          footer!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    final animatedSheet = sheetAnimation == null
        ? sheetContent
        : RepaintBoundary(
            child: AnimatedBuilder(
              animation: sheetAnimation!,
              child: sheetContent,
              builder: (context, child) {
                final raw = ((sheetAnimation!.value - 0.06) / 0.50).clamp(
                  0.0,
                  1.0,
                );
                final t = _drawerCurve.transform(raw);
                return Transform.translate(
                  offset: Offset(0, 32 * (1.0 - t)),
                  child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                );
              },
            ),
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: c.bg,
          body: ColoredBox(
            color: c.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BrandedHeaderContainer(
                  maxFormWidth: maxFormWidth,
                  child: header,
                ),
                Expanded(child: animatedSheet),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandedHeaderContainer extends StatelessWidget {
  const _BrandedHeaderContainer({
    required this.maxFormWidth,
    required this.child,
  });

  final double maxFormWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ColoredBox(
      color: c.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SabtSpace.xl,
            SabtSpace.m,
            SabtSpace.xl,
            SabtSpace.xxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxFormWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Шапка двухшагового сценария («Регистрация», «Восстановление доступа»):
/// кнопка «Назад», 2-сегментная полоска прогресса, счётчик `1 / 2`, заголовок и подзаголовок.
class SabtAuthStepHeader extends StatelessWidget {
  const SabtAuthStepHeader({
    super.key,
    required this.step,
    required this.totalSteps,
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final int step;
  final int totalSteps;
  final String title;
  final String subtitle;
  final VoidCallback onBack;

  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _AuthHeaderBackButton(onPressed: onBack),
            const SizedBox(width: SabtSpace.m),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Row(
                    children: [
                      for (var i = 1; i <= totalSteps; i++) ...[
                        if (i > 1) const SizedBox(width: 6),
                        Expanded(
                          child: AnimatedContainer(
                            duration: duration,
                            curve: _easeOut,
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: SabtSpace.m),
            SizedBox(
              width: 40,
              child: Text(
                '$step / $totalSteps',
                textAlign: TextAlign.right,
                style: SabtText.captionStrong.copyWith(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontFeatures: SabtText.tabular,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: SabtSpace.l),
        AnimatedSwitcher(
          duration: duration,
          switchInCurve: _easeOut,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.centerLeft,
            children: [...previousChildren, ?currentChild],
          ),
          child: Column(
            key: ValueKey('$step-$title'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: SabtText.title1.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: SabtText.footnote.copyWith(
                  color: Colors.white.withValues(alpha: 0.80),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AuthHeaderBackButton extends StatelessWidget {
  const _AuthHeaderBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const size = SabtSize.iconButton;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.6),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
    );

    void handleTap() {
      HapticFeedback.selectionClick();
      onPressed();
    }

    final l10n = context.l10n;
    return Tooltip(
      message: l10n.back,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: l10n.back,
        onTap: handleTap,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: SabtSize.minTouch,
          child: Center(
            child: Material(
              color: Colors.white.withValues(alpha: 0.14),
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: handleTap,
                customBorder: shape,
                splashColor: Colors.white.withValues(alpha: 0.20),
                highlightColor: Colors.white.withValues(alpha: 0.12),
                child: const SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: Icon(
                      AppIcons.chevronLeft,
                      size: 19,
                      color: Colors.white,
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

/// Чип с номером телефона на шаге SMS-кода и быстрым переходом к изменению номера.
class SabtAuthPhoneChip extends StatelessWidget {
  const SabtAuthPhoneChip({super.key, required this.prettyPhone, this.onEdit});

  final String prettyPhone;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(SabtRadius.tile);

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onEdit!();
                },
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  prettyPhone,
                  style: SabtText.footnoteStrong.copyWith(
                    color: c.textPrimary,
                    fontFeatures: SabtText.tabular,
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 10),
                  Container(width: 1, height: 14, color: c.border),
                  const SizedBox(width: 10),
                  Text(
                    context.l10n.edit,
                    style: SabtText.captionStrong.copyWith(
                      color: c.primaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Поле пароля с плавным переключателем видимости и опциональным действием в строке заголовка.
class SabtAuthPasswordField extends StatelessWidget {
  const SabtAuthPasswordField({
    super.key,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    this.label,
    this.hintText,
    this.errorText,
    this.labelTrailing,
    this.autofillHints,
    this.textInputAction = TextInputAction.done,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final String? label;
  final String? hintText;
  final String? errorText;
  final Widget? labelTrailing;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final resolvedLabel = label ?? l10n.passwordLabel;
    final resolvedHint = hintText ?? l10n.passwordHint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: SabtSpace.s,
          runSpacing: SabtSpace.xs,
          children: [
            ExcludeSemantics(
              child: Text(
                resolvedLabel,
                style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
              ),
            ),
            ?labelTrailing,
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          label: resolvedLabel,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: resolvedHint,
              errorText: errorText,
              suffixIcon: IconButton(
                tooltip: obscureText ? l10n.showPassword : l10n.hidePassword,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onToggleVisibility();
                },
                icon: AnimatedSwitcher(
                  duration: reducedMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  switchInCurve: _easeOut,
                  transitionBuilder: (iconChild, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                      child: iconChild,
                    ),
                  ),
                  child: Icon(
                    obscureText ? AppIcons.eye : AppIcons.eyeSlash,
                    key: ValueKey(obscureText),
                    size: 20,
                    color: c.textTertiary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Плавно раскрывающийся баннер ошибки авторизации.
class SabtAuthErrorBanner extends StatelessWidget {
  const SabtAuthErrorBanner({super.key, required this.message});

  final String? message;

  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSize(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: _easeOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        switchInCurve: _easeOut,
        child: message == null
            ? const SizedBox.shrink()
            : Padding(
                key: ValueKey(message),
                padding: const EdgeInsets.only(top: SabtSpace.m),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
                          message!,
                          style: SabtText.footnoteMedium.copyWith(
                            color: c.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// Затухающая горизонтальная встряска формы при ошибке валидации/входа.
class SabtAuthShake extends StatelessWidget {
  const SabtAuthShake({
    super.key,
    required this.controller,
    required this.child,
  });

  final AnimationController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final t = controller.value;
        final dx = controller.isAnimating
            ? math.sin(t * math.pi * 3) * (1.0 - t) * 6.0
            : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Композиторное каскадное появление элемента (только opacity + translateY).
class SabtAuthReveal extends StatelessWidget {
  const SabtAuthReveal({
    super.key,
    required this.animation,
    required this.begin,
    required this.end,
    this.offsetY = 14,
    required this.child,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final double offsetY;
  final Widget child;

  static const _easeOut = Cubic(0.23, 1, 0.32, 1);

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final raw = ((animation.value - begin) / (end - begin)).clamp(
            0.0,
            1.0,
          );
          final t = _easeOut.transform(raw);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, offsetY * (1.0 - t)),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
