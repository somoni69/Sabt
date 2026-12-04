import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/theme/sabt_colors.dart';

extension SabtThemeContext on BuildContext {
  SabtColors get colors =>
      Theme.of(this).extension<SabtColors>() ?? SabtColors.light;
}
