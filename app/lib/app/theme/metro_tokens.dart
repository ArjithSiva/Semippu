import 'package:material_ui/material_ui.dart';

/// Metro Poster design tokens locked during Phase 0.
///
/// Verified WCAG 2.1 contrast ratios for normal text:
/// - Light: Ink Black on Newsprint = 16.59:1, White on Cobalt = 6.65:1,
///   Ink on Marigold = 12.64:1, White on Vermilion = 4.85:1, White on Mint = 4.51:1.
/// - Dark: Ivory on Carbon = 16.88:1, Bright Signal on Panel = 6.94:1,
///   Ink on Marigold = 12.64:1, Coral Alert on Panel = 6.01:1, Mint Light on Panel = 9.68:1.
@immutable
class MetroTokens {
  const MetroTokens._();

  // Typography (bundled TTFs in assets/fonts/)
  static const String displayFont = 'BalooThambi2';
  static const String bodyFont = 'HindMadurai';

  // Core motion duration (snappy <200ms)
  static const Duration fastMotion = Duration(milliseconds: 160);
  static const Duration normalMotion = Duration(milliseconds: 190);

  // Geometry
  static const double borderWidth = 2.5;
  static const double borderWidthThin = 2.0;
  static const double radiusSm = 6.0;
  static const double radiusMd = 8.0;
  static const Offset shadowOffset = Offset(4, 4);
  static const Offset shadowOffsetSm = Offset(3, 3);

  // Light palette
  static const Color newsprint = Color(0xFFF5F3EC);
  static const Color newsprintAlt = Color(0xFFEAE6D8);
  static const Color inkBlack = Color(0xFF141414);
  static const Color inkMutedLight = Color(0xFF454545);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color cobaltSignal = Color(0xFF1B4FD8);
  static const Color vermilion = Color(0xFFD92B2B);
  static const Color marigold = Color(0xFFFFD12A);
  static const Color mintReceipt = Color(0xFF1E8755);
  static const Color flagBgLight = Color(0xFFFDE5E5);

  // Dark palette (True AMOLED pure black)
  static const Color carbon = Color(0xFF000000);
  static const Color panel = Color(0xFF000000);
  static const Color panelAlt = Color(0xFF0E0E0E);
  static const Color ivory = Color(0xFFF5F3EC);
  static const Color mutedDark = Color(0xFFC2C4C8);
  static const Color brightSignal = Color(0xFF7AA6FF);
  static const Color coralAlert = Color(0xFFFF7878);
  static const Color mintLight = Color(0xFF4ADE96);
  static const Color flagBgDark = Color(0xFF2B0E0E);
  static const Color shadowDark = Color(0x803D3D3D);
}

@immutable
class MetroColors extends ThemeExtension<MetroColors> {
  const MetroColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.inkMuted,
    required this.border,
    required this.shadow,
    required this.primary,
    required this.onPrimary,
    required this.alert,
    required this.onAlert,
    required this.alertText,
    required this.alertBg,
    required this.highlight,
    required this.onHighlight,
    required this.savings,
    required this.onSavings,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color inkMuted;
  final Color border;
  final Color shadow;
  final Color primary;
  final Color onPrimary;
  final Color alert;
  final Color onAlert;
  final Color alertText;
  final Color alertBg;
  final Color highlight;
  final Color onHighlight;
  final Color savings;
  final Color onSavings;

  static const MetroColors light = MetroColors(
    bg: MetroTokens.newsprint,
    surface: MetroTokens.surfaceWhite,
    surfaceAlt: MetroTokens.newsprintAlt,
    ink: MetroTokens.inkBlack,
    inkMuted: MetroTokens.inkMutedLight,
    border: MetroTokens.inkBlack,
    shadow: MetroTokens.inkBlack,
    primary: MetroTokens.cobaltSignal,
    onPrimary: MetroTokens.surfaceWhite,
    alert: MetroTokens.vermilion,
    onAlert: MetroTokens.surfaceWhite,
    alertText: Color(0xFFB81F1F),
    alertBg: MetroTokens.flagBgLight,
    highlight: MetroTokens.marigold,
    onHighlight: MetroTokens.inkBlack,
    savings: MetroTokens.mintReceipt,
    onSavings: MetroTokens.surfaceWhite,
  );

  static const MetroColors dark = MetroColors(
    bg: MetroTokens.carbon,
    surface: MetroTokens.panel,
    surfaceAlt: MetroTokens.panelAlt,
    ink: MetroTokens.ivory,
    inkMuted: MetroTokens.mutedDark,
    border: MetroTokens.ivory,
    shadow: MetroTokens.shadowDark,
    primary: MetroTokens.brightSignal,
    onPrimary: MetroTokens.carbon,
    alert: MetroTokens.vermilion,
    onAlert: MetroTokens.surfaceWhite,
    alertText: MetroTokens.coralAlert,
    alertBg: MetroTokens.flagBgDark,
    highlight: MetroTokens.marigold,
    onHighlight: MetroTokens.inkBlack,
    savings: MetroTokens.mintLight,
    onSavings: Color(0xFF0F241A),
  );

  @override
  MetroColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? ink,
    Color? inkMuted,
    Color? border,
    Color? shadow,
    Color? primary,
    Color? onPrimary,
    Color? alert,
    Color? onAlert,
    Color? alertText,
    Color? alertBg,
    Color? highlight,
    Color? onHighlight,
    Color? savings,
    Color? onSavings,
  }) {
    return MetroColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      alert: alert ?? this.alert,
      onAlert: onAlert ?? this.onAlert,
      alertText: alertText ?? this.alertText,
      alertBg: alertBg ?? this.alertBg,
      highlight: highlight ?? this.highlight,
      onHighlight: onHighlight ?? this.onHighlight,
      savings: savings ?? this.savings,
      onSavings: onSavings ?? this.onSavings,
    );
  }

  @override
  MetroColors lerp(ThemeExtension<MetroColors>? other, double t) {
    if (other is! MetroColors) return this;
    return MetroColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      alert: Color.lerp(alert, other.alert, t)!,
      onAlert: Color.lerp(onAlert, other.onAlert, t)!,
      alertText: Color.lerp(alertText, other.alertText, t)!,
      alertBg: Color.lerp(alertBg, other.alertBg, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      onHighlight: Color.lerp(onHighlight, other.onHighlight, t)!,
      savings: Color.lerp(savings, other.savings, t)!,
      onSavings: Color.lerp(onSavings, other.onSavings, t)!,
    );
  }
}

extension MetroColorsX on BuildContext {
  MetroColors get metro =>
      Theme.of(this).extension<MetroColors>() ?? MetroColors.light;
}
