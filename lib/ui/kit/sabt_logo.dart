import 'package:material_ui/material_ui.dart';

/// Фирменный логотип Sabt (фиолетовый для светлого фона и белый для тёмного/брендового).
class SabtLogo extends StatelessWidget {
  const SabtLogo({super.key, this.height = 34, this.onDark = false});

  static const String assetDefault = 'assets/logo/sabt_logo.png';
  static const String assetWhite = 'assets/logo/sabt_logo_white.png';
  static const double aspectRatio = 1024 / 465;

  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      onDark ? assetWhite : assetDefault,
      width: height * aspectRatio,
      height: height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      semanticLabel: 'Sabt',
    );
  }
}
