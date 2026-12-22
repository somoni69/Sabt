import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Циферблат и блики рисуются один раз, при жесте движется весь слой.
class WelcomeDial extends StatelessWidget {
  const WelcomeDial({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DialPainter(context.colors),
      child: const SizedBox.square(
        dimension: 288,
        child: Center(child: SabtLogo(height: 58, onDark: true)),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter(this.colors);

  final SabtColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final light = colors.onPrimary;
    const radius = 115.0;
    final lens = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint();

    canvas.drawShadow(
      Path()..addOval(lens),
      colors.onPrimaryTint.withValues(alpha: 0.55),
      12,
      false,
    );
    paint.shader = RadialGradient(
      center: const Alignment(-0.22, -0.35),
      radius: 0.77,
      colors: [
        colors.chartBar,
        colors.primary,
        colors.primaryPressed,
        colors.chartBar,
      ],
      stops: const [0, 0.52, 0.78, 1],
    ).createShader(lens);
    canvas.drawOval(lens, paint);

    // Свет, преломлённый у кромки стекла.
    paint.shader = RadialGradient(
      colors: [
        light.withValues(alpha: 0),
        light.withValues(alpha: 0.09),
        light.withValues(alpha: 0.38),
        light.withValues(alpha: 0.12),
      ],
      stops: const [0.78, 0.91, 0.98, 1],
    ).createShader(lens);
    canvas.drawOval(lens, paint);

    paint.shader = LinearGradient(
      begin: const Alignment(0.08, 0.32),
      end: Alignment.bottomCenter,
      colors: [
        light.withValues(alpha: 0),
        light.withValues(alpha: 0.05),
        light.withValues(alpha: 0.36),
        light.withValues(alpha: 0.9),
      ],
      stops: const [0, 0.42, 0.83, 1],
    ).createShader(lens);
    canvas.drawOval(lens, paint);

    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = SweepGradient(
        colors: [
          light.withValues(alpha: 0.18),
          light,
          light.withValues(alpha: 0.22),
          light,
          light.withValues(alpha: 0.18),
        ],
        stops: const [0, 0.22, 0.44, 0.66, 1],
      ).createShader(lens);
    canvas.drawOval(lens, paint);

    paint
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          light.withValues(alpha: 0),
          light.withValues(alpha: 0.7),
          light.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(lens.left + 8, lens.top, 134, radius));
    canvas.drawArc(lens.deflate(7), -2.74, 1.35, false, paint);

    paint.shader = null;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var minute = 0; minute < 60; minute++) {
      final hour = minute % 5 == 0;
      paint
        ..strokeWidth = hour ? 2.2 : 1.2
        ..color = light.withValues(alpha: hour ? 0.76 : 0.32);
      canvas.drawLine(
        Offset(0, hour ? -128 : -133),
        const Offset(0, -138),
        paint,
      );
      canvas.rotate(math.pi / 30);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) => oldDelegate.colors != colors;
}
