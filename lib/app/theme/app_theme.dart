import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sabt_lite/app/theme/sabt_colors.dart';
import 'package:sabt_lite/app/theme/sabt_dimens.dart';
import 'package:sabt_lite/app/theme/sabt_typography.dart';

/// Светлая тема `Sabt Business Lite` на токенах [SabtColors.light].
abstract final class AppTheme {
  static ThemeData light() {
    const c = SabtColors.light;

    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryTint,
      onPrimaryContainer: c.onPrimaryTint,
      secondary: c.primaryText,
      onSecondary: c.onPrimary,
      secondaryContainer: c.primaryTint,
      onSecondaryContainer: c.onPrimaryTint,
      error: c.dangerAccent,
      onError: c.onPrimary,
      errorContainer: c.dangerBg,
      onErrorContainer: c.danger,
      surface: c.bg,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceAlt,
      surfaceContainerHighest: c.surfaceAlt,
      surfaceTint: Colors.transparent,
      outline: c.border,
      outlineVariant: c.divider,
      inverseSurface: c.inverseBg,
      onInverseSurface: c.onInverse,
      scrim: c.scrim,
      shadow: c.textPrimary,
    );

    OutlineInputBorder inputBorder(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(SabtRadius.input),
          ),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: SabtText.fontFamily,
      textTheme: TextTheme(
        titleLarge: SabtText.title1.copyWith(color: c.textPrimary),
        titleMedium: SabtText.calloutStrong.copyWith(color: c.textPrimary),
        bodyLarge: SabtText.body.copyWith(color: c.textPrimary),
        bodyMedium: SabtText.body.copyWith(color: c.textPrimary),
        bodySmall: SabtText.footnote.copyWith(color: c.textSecondary),
        labelLarge: SabtText.bodyStrong.copyWith(color: c.textPrimary),
      ),
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.divider,
      splashFactory: InkRipple.splashFactory,
      highlightColor: c.primaryTint.withValues(alpha: 0.45),
      splashColor: c.primaryTint.withValues(alpha: 0.65),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      extensions: const [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        modalBackgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SabtRadius.sheet),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        hintStyle: SabtText.input.copyWith(color: c.textDisabled),
        border: inputBorder(c.border, 1),
        enabledBorder: inputBorder(c.border, 1),
        disabledBorder: inputBorder(c.divider, 1),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(SabtRadius.input),
          ),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.2),
        selectionHandleColor: c.primary,
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: c.primary,
        scaffoldBackgroundColor: c.bg,
        barBackgroundColor: c.bg,
        textTheme: CupertinoTextThemeData(
          primaryColor: c.primary,
          textStyle: SabtText.body.copyWith(color: c.textPrimary),
        ),
      ),
    );
  }
}
