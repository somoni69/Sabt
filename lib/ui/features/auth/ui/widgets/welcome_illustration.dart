import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:sabt/ui/features/auth/ui/widgets/welcome_dial.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Иллюстрация не обращается к расписанию: до входа показываем только пример.
class WelcomeIllustration extends StatefulWidget {
  const WelcomeIllustration({
    super.key,
    required this.progress,
    this.orbit = kAlwaysDismissedAnimation,
  });

  final Animation<double> progress;
  final Animation<double> orbit;

  @override
  State<WelcomeIllustration> createState() => _WelcomeIllustrationState();
}

class _WelcomeIllustrationState extends State<WelcomeIllustration> {
  static const _orbitCenter = Offset(0, -45);
  static const _orbitRadiusX = 132.0;
  static const _orbitRadiusY = 118.0;

  // (иконка, стартовый угол на орбите, размер, наклон стикера, акцентный цвет)
  static const _stickers = [
    (PhosphorIconsDuotone.scissors, -2.50, 76.0, -0.76, Color(0xFFFF998C)),
    (PhosphorIconsDuotone.barbell, -1.48, 62.0, -0.30, Color(0xFF9CE3D3)),
    (PhosphorIconsDuotone.camera, -0.46, 71.0, 0.22, Color(0xFFFFC366)),
    (PhosphorIconsDuotone.flowerLotus, 0.54, 64.0, 0.18, Color(0xFFFFAECF)),
    (PhosphorIconsDuotone.hairDryer, 1.62, 57.0, 0.32, Color(0xFFD7BEFF)),
    (PhosphorIconsDuotone.wrench, 2.66, 57.0, -0.21, Color(0xFF94D6FF)),
  ];

  late Listenable _stickerMotion;

  @override
  void initState() {
    super.initState();
    _stickerMotion = Listenable.merge([widget.progress, widget.orbit]);
  }

  @override
  void didUpdateWidget(WelcomeIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress ||
        oldWidget.orbit != widget.orbit) {
      _stickerMotion = Listenable.merge([widget.progress, widget.orbit]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sabt',
      image: true,
      excludeSemantics: true,
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          child: SizedBox(
            width: 380,
            height: 424,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < _stickers.length; i++) _sticker(i),
                AnimatedBuilder(
                  animation: widget.progress,
                  child: const RepaintBoundary(child: WelcomeDial()),
                  builder: (context, child) {
                    final t = const Interval(
                      0,
                      0.75,
                      curve: Curves.easeOutCubic,
                    ).transform(widget.progress.value);
                    final scale = 1 - 0.42 * t;
                    final stretch = 0.08 * math.sin(math.pi * t);
                    return Transform.translate(
                      offset: Offset(0, -22 - 23 * t),
                      child: Transform.scale(
                        scaleX: scale - stretch,
                        scaleY: scale + stretch,
                        child: child,
                      ),
                    );
                  },
                ),
                Transform.translate(
                  offset: const Offset(0, 164),
                  child: _ExampleSlot(progress: widget.progress),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sticker(int index) {
    final (icon, baseAngle, size, tilt, color) = _stickers[index];
    final start = 0.06 + index * 0.052;
    final interval = Interval(start, start + 0.65);
    return AnimatedBuilder(
      animation: _stickerMotion,
      child: RepaintBoundary(
        child: _Sticker(icon: icon, size: size, color: color),
      ),
      builder: (context, child) {
        final t = interval.transform(widget.progress.value);
        final lift = Curves.easeOutBack.transform(t);
        final orbitPhase = widget.orbit.value * 2 * math.pi;
        final theta = baseAngle + orbitPhase;
        final radial = Offset(
          math.cos(theta) * _orbitRadiusX,
          math.sin(theta) * _orbitRadiusY,
        );
        final bend = math.sin(math.pi * t) * 16;
        // Мягкое периодическое покачивание (2 полных цикла за оборот без шва).
        final bob = math.sin(orbitPhase * 2 + index * 1.1) * 3.5;
        final sway = math.sin(orbitPhase * 2 + index * 1.4) * 0.06;
        return Opacity(
          opacity: (t * 3).clamp(0.0, 1.0),
          child: Transform.translate(
            offset:
                _orbitCenter +
                radial * lift +
                Offset(bend * radial.dx.sign, 24 * (1 - t) + bob * t),
            child: Transform.rotate(
              angle: tilt + sway * t + (1 - t) * radial.dx.sign * 0.65,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({required this.icon, required this.size, required this.color});

  final PhosphorDuotoneIconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Белая вырубка повторяет контур инструмента, а не рамку его виджета.
    final outline = icon.secondary;
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          String.fromCharCode(outline.codePoint),
          style: TextStyle(
            inherit: false,
            fontFamily: outline.fontFamily,
            package: outline.fontPackage,
            fontSize: size,
            height: 1,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeJoin = StrokeJoin.round
              ..color = c.onPrimary,
            shadows: [
              Shadow(
                color: c.inverseBg.withValues(alpha: 0.36),
                offset: const Offset(0, 5),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        PhosphorIcon(
          icon,
          size: size,
          color: c.primaryPressed,
          duotoneSecondaryColor: color,
          duotoneSecondaryOpacity: 1,
        ),
      ],
    );
  }
}

class _ExampleSlot extends StatelessWidget {
  const _ExampleSlot({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final booked = progress.drive(
      CurveTween(curve: const Interval(0.56, 1, curve: Curves.easeOutCubic)),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        FadeTransition(
          opacity: ReverseAnimation(booked),
          child: SabtDashedBox(
            radius: 24,
            borderColor: c.onPrimary.withValues(alpha: 0.55),
            backgroundColor: c.primary.withValues(alpha: 0.5),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              child: Text(
                '11:30   ·   ${l10n.slotFree}',
                style: SabtText.calloutStrong.copyWith(color: c.onPrimary),
              ),
            ),
          ),
        ),
        FadeTransition(
          opacity: booked,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1).animate(booked),
            child: Container(
              width: 270,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(SabtRadius.card),
                boxShadow: [
                  BoxShadow(
                    offset: const Offset(0, 8),
                    blurRadius: 20,
                    color: c.inverseBg.withValues(alpha: 0.16),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _label(context, '11:30', '45 ${l10n.minUnit}'),
                  Container(
                    width: 1,
                    height: 34,
                    color: c.border,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  Expanded(
                    child: _label(context, 'Мадина', l10n.welcomeService),
                  ),
                  Icon(AppIcons.tickCircle, size: 30, color: c.successAccent),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(BuildContext context, String title, String subtitle) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SabtText.bodyStrong.copyWith(color: context.colors.textPrimary),
      ),
      Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SabtText.footnote.copyWith(color: context.colors.textSecondary),
      ),
    ],
  );
}
