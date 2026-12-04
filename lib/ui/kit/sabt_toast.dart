import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/app/theme/sabt_dimens.dart';
import 'package:sabt_lite/app/theme/sabt_typography.dart';
import 'package:sabt_lite/app/theme/theme_context.dart';

/// Всплывающее уведомление Sabt Lite (`inverseBg` + `onInverse`, радиус 14).
abstract final class SabtToast {
  static void show(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final c = context.colors;

    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: SabtText.footnoteMedium.copyWith(color: c.onInverse),
          ),
          backgroundColor: c.inverseBg,
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          duration: const Duration(milliseconds: 2400),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SabtRadius.button),
          ),
        ),
      );
  }
}
