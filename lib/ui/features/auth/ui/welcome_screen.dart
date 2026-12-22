import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/ui/features/auth/ui/widgets/welcome_illustration.dart';
import 'package:sabt/ui/features/more/widgets/language_sheet.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Первое знакомство с Sabt. Вход доступен на обоих этапах.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  // Медленная орбита стикеров вокруг циферблата (~9.5°/с, бесшовный цикл).
  late final _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 38),
  );
  late final _sheetPosition = Tween(begin: const Offset(0, 1), end: Offset.zero)
      .chain(
        CurveTween(
          curve: const Interval(0.35, 1, curve: Cubic(0.32, 0.72, 0, 1)),
        ),
      )
      .animate(_progress);
  late final _introOpacity = Tween<double>(
    begin: 1,
    end: 0,
  ).chain(CurveTween(curve: const Interval(0, 0.32))).animate(_progress);
  final _sheetFocus = FocusNode();
  bool _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealed = true;
      _progress.value = 1;
      _orbit.stop();
    } else if (_revealed && !_orbit.isAnimating) {
      _orbit.repeat();
    }
  }

  @override
  void dispose() {
    _sheetFocus.dispose();
    _orbit.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _reveal() {
    if (_revealed) return;
    HapticFeedback.selectionClick();
    setState(() => _revealed = true);
    _progress.forward();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _orbit.repeat();
    }
    final announcement = context.l10n.welcomeTitle;
    final direction = Directionality.of(context);
    final view = View.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sheetFocus.requestFocus();
      SemanticsService.sendAnnouncement(view, announcement, direction);
    });
  }

  void _resetDrag() {
    if (_revealed || _progress.isDismissed) return;
    _progress.animateBack(
      0,
      curve: Curves.easeOutCubic,
      duration: const Duration(milliseconds: 180),
    );
  }

  void _endDrag(DragEndDetails details) {
    final speed = details.velocity.pixelsPerSecond.dy;
    if (speed < -350 || (speed < 350 && _progress.value >= 0.35)) {
      _reveal();
    } else {
      _resetDrag();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final halo = Color.lerp(c.primary, c.chartBar, 0.52)!;
    final travel = (MediaQuery.sizeOf(context).height * 0.22).clamp(120, 200);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _revealed ? c.bg : c.primaryPressed,
        systemNavigationBarIconBrightness: _revealed
            ? Brightness.dark
            : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: c.primary,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.28),
              radius: 1.05,
              colors: [halo, c.primary, c.primaryPressed],
              stops: const [0, 0.54, 1],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _WelcomeHeader(onLogin: widget.onLogin),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: _revealed ? null : _reveal,
                    onVerticalDragStart: _revealed
                        ? null
                        : (_) => _progress.stop(),
                    onVerticalDragUpdate: _revealed
                        ? null
                        : (drag) => _progress.value -= drag.delta.dy / travel,
                    onVerticalDragEnd: _revealed ? null : _endDrag,
                    onVerticalDragCancel: _revealed ? null : _resetDrag,
                    child: LayoutBuilder(
                      builder: (context, bounds) => Column(
                        children: [
                          Expanded(
                            child: WelcomeIllustration(
                              progress: _progress,
                              orbit: _orbit,
                            ),
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: bounds.maxHeight * 0.62,
                            ),
                            child: _footer(),
                          ),
                        ],
                      ),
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

  Widget _footer() {
    // Оба состояния занимают одно место: поднимающийся лист не сдвигает часы.
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        _step(
          active: _revealed,
          child: SlideTransition(
            position: _sheetPosition,
            child: _WelcomeSheet(
              focusNode: _sheetFocus,
              onRegister: widget.onRegister,
            ),
          ),
        ),
        _step(
          active: !_revealed,
          child: FadeTransition(
            opacity: _introOpacity,
            child: _WelcomeIntro(onPressed: _reveal),
          ),
        ),
      ],
    );
  }

  Widget _step({required bool active, required Widget child}) => ExcludeFocus(
    excluding: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: IgnorePointer(ignoring: !active, child: child),
    ),
  );
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final locale = context.maybeLocaleController;
    final style =
        TextButton.styleFrom(
          foregroundColor: c.onPrimary,
          textStyle: SabtText.calloutStrong,
          minimumSize: const Size.square(SabtSize.minTouch),
        ).copyWith(
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: c.onPrimary, width: 2)
                : BorderSide.none,
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(SabtSpace.s),
      child: Row(
        children: [
          if (locale != null)
            TextButton(
              onPressed: () => showLanguageSheet(context, controller: locale),
              style: style,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: LanguageFlagBadge(
                      language: context.lang,
                      width: 26,
                      height: 18,
                    ),
                  ),
                  const SizedBox(width: SabtSpace.s),
                  Text(
                    context.lang.shortBadge,
                    semanticsLabel:
                        '${context.l10n.languageTitle}: '
                        '${context.lang.nativeName} '
                        '(${context.lang.shortBadge})',
                  ),
                  const SizedBox(width: SabtSpace.xs),
                  const ExcludeSemantics(
                    child: Icon(AppIcons.chevronDown, size: 14),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onLogin,
                style: style,
                child: Text(context.l10n.loginButton),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeIntro extends StatelessWidget {
  const _WelcomeIntro({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l10n.welcomeIntro,
                style: SabtText.title1.copyWith(color: c.onPrimary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 36),
            TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(foregroundColor: c.onPrimary)
                  .copyWith(
                    side: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.focused)
                          ? BorderSide(color: c.onPrimary, width: 2)
                          : BorderSide.none,
                    ),
                  ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: RotatedBox(
                      quarterTurns: 2,
                      child: Icon(
                        AppIcons.chevronDown,
                        color: c.onPrimary,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: SabtSpace.s),
                  Text(
                    context.l10n.welcomeGesture,
                    textAlign: TextAlign.center,
                    style: SabtText.footnoteMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeSheet extends StatelessWidget {
  const _WelcomeSheet({required this.focusNode, required this.onRegister});

  final FocusNode focusNode;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Focus(
                    focusNode: focusNode,
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: SabtText.title1.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(height: SabtSpace.s),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      l10n.welcomeDescription,
                      textAlign: TextAlign.center,
                      style: SabtText.body.copyWith(color: c.textSecondary),
                    ),
                  ),
                  const SizedBox(height: SabtSpace.xxl),
                  SabtButton(
                    label: l10n.createAccountByPhone,
                    onPressed: onRegister,
                    expand: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
