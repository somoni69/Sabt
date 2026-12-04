import 'package:material_ui/material_ui.dart';

/// Цвета одного статуса записи: полоска/точка, фон бейджа и текст.
@immutable
class StatusPalette {
  const StatusPalette({
    required this.accent,
    required this.bg,
    required this.text,
  });

  final Color accent;
  final Color bg;
  final Color text;

  static StatusPalette lerp(StatusPalette a, StatusPalette b, double t) =>
      StatusPalette(
        accent: Color.lerp(a.accent, b.accent, t)!,
        bg: Color.lerp(a.bg, b.bg, t)!,
        text: Color.lerp(a.text, b.text, t)!,
      );
}

/// Семантические цвета Sabt Design System 2026 (только светлая тема для Lite).
/// Все виджеты берут цвета исключительно через `context.colors`.
@immutable
class SabtColors extends ThemeExtension<SabtColors> {
  const SabtColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.groupedBg,
    required this.groupedCell,
    required this.border,
    required this.divider,
    required this.controlTrack,
    required this.controlBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.primary,
    required this.primaryPressed,
    required this.primaryText,
    required this.onPrimary,
    required this.onPrimaryMuted,
    required this.primaryTint,
    required this.onPrimaryTint,
    required this.primaryTintStrong,
    required this.primarySelectedBg,
    required this.primaryDisabled,
    required this.onPrimaryDisabled,
    required this.inverseBg,
    required this.onInverse,
    required this.success,
    required this.successBg,
    required this.successAccent,
    required this.warning,
    required this.warningBg,
    required this.warningAccent,
    required this.warningBorder,
    required this.danger,
    required this.dangerBg,
    required this.dangerAccent,
    required this.chartBar,
    required this.chartBarSelected,
    required this.chartTrack,
    required this.scrim,
    required this.statusPending,
    required this.statusInProgress,
    required this.statusCompleted,
    required this.statusCancelled,
    required this.statusNoShow,
    required this.statusQuick,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color groupedBg;
  final Color groupedCell;
  final Color border;
  final Color divider;
  final Color controlTrack;
  final Color controlBorder;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;

  final Color primary;
  final Color primaryPressed;
  final Color primaryText;
  final Color onPrimary;
  final Color onPrimaryMuted;
  final Color primaryTint;
  final Color onPrimaryTint;
  final Color primaryTintStrong;
  final Color primarySelectedBg;
  final Color primaryDisabled;
  final Color onPrimaryDisabled;

  final Color inverseBg;
  final Color onInverse;

  final Color success;
  final Color successBg;
  final Color successAccent;

  final Color warning;
  final Color warningBg;
  final Color warningAccent;
  final Color warningBorder;

  final Color danger;
  final Color dangerBg;
  final Color dangerAccent;

  final Color chartBar;
  final Color chartBarSelected;
  final Color chartTrack;

  final Color scrim;

  final StatusPalette statusPending;
  final StatusPalette statusInProgress;
  final StatusPalette statusCompleted;
  final StatusPalette statusCancelled;
  final StatusPalette statusNoShow;
  final StatusPalette statusQuick;

  static const light = SabtColors(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFF6F5F9),
    surfaceAlt: Color(0xFFF3F2F7),
    groupedBg: Color(0xFFF3F2F7),
    groupedCell: Color(0xFFFFFFFF),
    border: Color(0xFFE8E6EF),
    divider: Color(0xFFF1F0F5),
    controlTrack: Color(0xFFD9D6E2),
    controlBorder: Color(0xFFC9C6D3),
    textPrimary: Color(0xFF1C1B22),
    textSecondary: Color(0xFF55525F),
    textTertiary: Color(0xFF6B6878),
    textDisabled: Color(0xFF8A8796),
    primary: Color(0xFF574A9C),
    primaryPressed: Color(0xFF463B85),
    primaryText: Color(0xFF574A9C),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryMuted: Color(0xCCE4E0F5),
    primaryTint: Color(0xFFEFEBFB),
    onPrimaryTint: Color(0xFF463B85),
    primaryTintStrong: Color(0xFFE4DEF8),
    primarySelectedBg: Color(0xFFFBFAFE),
    primaryDisabled: Color(0xFFD9D4EE),
    onPrimaryDisabled: Color(0xFFFFFFFF),
    inverseBg: Color(0xFF1C1B22),
    onInverse: Color(0xFFFFFFFF),
    success: Color(0xFF22693F),
    successBg: Color(0xFFEAF5EE),
    successAccent: Color(0xFF2E8B57),
    warning: Color(0xFF7A4F00),
    warningBg: Color(0xFFFEF8EC),
    warningAccent: Color(0xFFD9921A),
    warningBorder: Color(0xFFF0D49B),
    danger: Color(0xFFA12622),
    dangerBg: Color(0xFFFCECEC),
    dangerAccent: Color(0xFFC9302C),
    chartBar: Color(0xFF8B80CB),
    chartBarSelected: Color(0xFF463B85),
    chartTrack: Color(0xFFEFEDF5),
    scrim: Color(0x731C1B22),
    statusPending: StatusPalette(
      accent: Color(0xFFD9921A),
      bg: Color(0xFFFEF8EC),
      text: Color(0xFF7A4F00),
    ),
    statusInProgress: StatusPalette(
      accent: Color(0xFF574A9C),
      bg: Color(0xFFF1EEFA),
      text: Color(0xFF574A9C),
    ),
    statusCompleted: StatusPalette(
      accent: Color(0xFF2E8B57),
      bg: Color(0xFFF3F9F5),
      text: Color(0xFF22693F),
    ),
    statusCancelled: StatusPalette(
      accent: Color(0xFFC9302C),
      bg: Color(0xFFF6F5F9),
      text: Color(0xFFA12622),
    ),
    statusNoShow: StatusPalette(
      accent: Color(0xFFC9302C),
      bg: Color(0xFFFCECEC),
      text: Color(0xFFA12622),
    ),
    statusQuick: StatusPalette(
      accent: Color(0xFF574A9C),
      bg: Color(0xFFF3F2F7),
      text: Color(0xFF1C1B22),
    ),
  );

  @override
  SabtColors copyWith() => this;

  @override
  SabtColors lerp(covariant SabtColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    StatusPalette s(StatusPalette a, StatusPalette b) =>
        StatusPalette.lerp(a, b, t);
    return SabtColors(
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      groupedBg: c(groupedBg, other.groupedBg),
      groupedCell: c(groupedCell, other.groupedCell),
      border: c(border, other.border),
      divider: c(divider, other.divider),
      controlTrack: c(controlTrack, other.controlTrack),
      controlBorder: c(controlBorder, other.controlBorder),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      textDisabled: c(textDisabled, other.textDisabled),
      primary: c(primary, other.primary),
      primaryPressed: c(primaryPressed, other.primaryPressed),
      primaryText: c(primaryText, other.primaryText),
      onPrimary: c(onPrimary, other.onPrimary),
      onPrimaryMuted: c(onPrimaryMuted, other.onPrimaryMuted),
      primaryTint: c(primaryTint, other.primaryTint),
      onPrimaryTint: c(onPrimaryTint, other.onPrimaryTint),
      primaryTintStrong: c(primaryTintStrong, other.primaryTintStrong),
      primarySelectedBg: c(primarySelectedBg, other.primarySelectedBg),
      primaryDisabled: c(primaryDisabled, other.primaryDisabled),
      onPrimaryDisabled: c(onPrimaryDisabled, other.onPrimaryDisabled),
      inverseBg: c(inverseBg, other.inverseBg),
      onInverse: c(onInverse, other.onInverse),
      success: c(success, other.success),
      successBg: c(successBg, other.successBg),
      successAccent: c(successAccent, other.successAccent),
      warning: c(warning, other.warning),
      warningBg: c(warningBg, other.warningBg),
      warningAccent: c(warningAccent, other.warningAccent),
      warningBorder: c(warningBorder, other.warningBorder),
      danger: c(danger, other.danger),
      dangerBg: c(dangerBg, other.dangerBg),
      dangerAccent: c(dangerAccent, other.dangerAccent),
      chartBar: c(chartBar, other.chartBar),
      chartBarSelected: c(chartBarSelected, other.chartBarSelected),
      chartTrack: c(chartTrack, other.chartTrack),
      scrim: c(scrim, other.scrim),
      statusPending: s(statusPending, other.statusPending),
      statusInProgress: s(statusInProgress, other.statusInProgress),
      statusCompleted: s(statusCompleted, other.statusCompleted),
      statusCancelled: s(statusCancelled, other.statusCancelled),
      statusNoShow: s(statusNoShow, other.statusNoShow),
      statusQuick: s(statusQuick, other.statusQuick),
    );
  }
}
