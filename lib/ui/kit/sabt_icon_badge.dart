import 'package:material_ui/material_ui.dart';

/// Семантическая палитра для фирменного squircle-бейджа иконок [SabtIconBadge].
enum SabtIconTone { violet, indigo, sky, emerald, amber, crimson, slate }

/// Выразительный тактильный squircle-бейдж с контрастной белой иконкой внутри.
/// Заменяет блёклые пастельные квадраты и даёт чёткую визуальную иерархию в стиле iOS.
class SabtIconBadge extends StatelessWidget {
  const SabtIconBadge({
    super.key,
    required this.icon,
    required this.tone,
    this.size = 36,
    this.iconSize,
  });

  final IconData icon;
  final SabtIconTone tone;
  final double size;
  final double? iconSize;

  static (Color top, Color bottom, Color shadow) _palette(SabtIconTone tone) =>
      switch (tone) {
        SabtIconTone.violet => (
          const Color(0xFF6859B3),
          const Color(0xFF4D3F92),
          const Color(0xFF574A9C),
        ),
        SabtIconTone.indigo => (
          const Color(0xFF5165F2),
          const Color(0xFF3A4BD4),
          const Color(0xFF4355E8),
        ),
        SabtIconTone.sky => (
          const Color(0xFF26A6F5),
          const Color(0xFF0E7FD3),
          const Color(0xFF1890E4),
        ),
        SabtIconTone.emerald => (
          const Color(0xFF28B463),
          const Color(0xFF1A8D4B),
          const Color(0xFF1F9D55),
        ),
        SabtIconTone.amber => (
          const Color(0xFFF3A11D),
          const Color(0xFFD67F0C),
          const Color(0xFFE58E15),
        ),
        SabtIconTone.crimson => (
          const Color(0xFFEA4749),
          const Color(0xFFC92A2D),
          const Color(0xFFDC383A),
        ),
        SabtIconTone.slate => (
          const Color(0xFF6A7187),
          const Color(0xFF4E5568),
          const Color(0xFF5B6175),
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (top, bottom, shadow) = _palette(tone);
    final resolvedIconSize = iconSize ?? (size * 0.52).roundToDouble();
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.56),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.22), width: 0.6),
    );

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
        shadows: [
          BoxShadow(
            color: shadow.withValues(alpha: 0.24),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: resolvedIconSize, color: Colors.white),
    );
  }
}
