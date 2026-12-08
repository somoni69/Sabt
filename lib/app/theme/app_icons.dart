import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Иконки Sabt:
/// - **Нижний бар (`SabtBottomNav`)**: сохранены исходные `IconsaxPlus` без изменений.
/// - **Системные контролы и навигация**: чёткие геометрические `PhosphorIconsBold`.
/// - **Контентные и статусные иконки**: выразительные заполненные `PhosphorIconsFill`.
abstract final class AppIcons {
  // --- Bottom App Bar (не менять) ---
  static const calendar = IconsaxPlusLinear.calendar;
  static const calendarBold = IconsaxPlusBold.calendar;
  static const category = IconsaxPlusLinear.category;
  static const categoryBold = IconsaxPlusBold.category;
  static const add = IconsaxPlusLinear.add;

  // --- Системные и навигационные иконки (Phosphor Bold) ---
  static const chevronLeft = PhosphorIconsBold.caretLeft;
  static const chevronRight = PhosphorIconsBold.caretRight;
  static const chevronDown = PhosphorIconsBold.caretDown;
  static const close = PhosphorIconsBold.x;
  static const plus = PhosphorIconsBold.plus;
  static const minus = PhosphorIconsBold.minus;
  static const copy = PhosphorIconsBold.copy;
  static const link = PhosphorIconsBold.linkSimple;
  static const search = PhosphorIconsBold.magnifyingGlass;
  static const eye = PhosphorIconsBold.eye;
  static const eyeSlash = PhosphorIconsBold.eyeSlash;
  static const logout = PhosphorIconsBold.signOut;
  static const refreshCircle = PhosphorIconsBold.arrowsClockwise;
  static const markAllRead = PhosphorIconsBold.checks;

  // --- Контентные, разделовые и статусные иконки (Phosphor Fill) ---
  static const tickCircle = PhosphorIconsFill.checkCircle;
  static const onlineBooking = PhosphorIconsFill.globe;
  static const shop = PhosphorIconsFill.tag;
  static const clock = PhosphorIconsFill.clock;
  static const trash = PhosphorIconsFill.trash;
  static const calendarCheck = PhosphorIconsFill.calendarCheck;
  static const calendarRemove = PhosphorIconsFill.calendarX;
  static const profile = PhosphorIconsFill.userCircle;
  static const lock = PhosphorIconsFill.lockKey;
  static const devices = PhosphorIconsFill.devices;
  static const mobile = PhosphorIconsFill.deviceMobile;
  static const monitor = PhosphorIconsFill.laptop;
  static const sms = PhosphorIconsFill.chatCircleText;
  static const securitySafe = PhosphorIconsFill.shieldCheck;
  static const warning = PhosphorIconsFill.warningCircle;
  static const notification = PhosphorIconsFill.bell;
  static const notificationActive = PhosphorIconsFill.bellRinging;
  static const chart = PhosphorIconsFill.chartBar;
  static const language = PhosphorIconsFill.translate;
}

/// Чёткий геометрический крестик закрытия «×» (нативный `PhosphorIconsBold.x`).
class CloseGlyph extends StatelessWidget {
  const CloseGlyph({super.key, this.size = 18, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Icon(AppIcons.close, size: size, color: color);
  }
}
