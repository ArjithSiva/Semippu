import 'package:material_ui/material_ui.dart';

import 'metro_tokens.dart';

ThemeData buildMetroTheme({required Brightness brightness}) {
  final isDark = brightness == Brightness.dark;
  final c = isDark ? MetroColors.dark : MetroColors.light;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.highlight,
    onSecondary: c.onHighlight,
    error: c.alert,
    onError: c.onAlert,
    surface: c.surface,
    onSurface: c.ink,
    outline: c.border,
  );

  final textTheme = TextTheme(
    displaySmall: TextStyle(
      fontFamily: MetroTokens.displayFont,
      fontSize: 30,
      fontWeight: FontWeight.w800,
      height: 1.2,
      color: c.ink,
    ),
    headlineMedium: TextStyle(
      fontFamily: MetroTokens.displayFont,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.22,
      color: c.ink,
    ),
    headlineSmall: TextStyle(
      fontFamily: MetroTokens.displayFont,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.25,
      color: c.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: MetroTokens.bodyFont,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: c.ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: MetroTokens.bodyFont,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.55,
      color: c.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: MetroTokens.bodyFont,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.55,
      color: c.ink,
    ),
    labelLarge: TextStyle(
      fontFamily: MetroTokens.bodyFont,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      height: 1.2,
      color: c.ink,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: c.bg,
    fontFamily: MetroTokens.bodyFont,
    textTheme: textTheme,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: MetroTokens.displayFont,
        fontSize: 21,
        fontWeight: FontWeight.w800,
        color: c.ink,
      ),
      shape: Border(
        bottom: BorderSide(color: c.border, width: MetroTokens.borderWidth),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: c.border,
      thickness: MetroTokens.borderWidthThin,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MetroTokens.radiusMd),
        side: BorderSide(color: c.border, width: MetroTokens.borderWidth),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 0,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
          side: BorderSide(color: c.border, width: MetroTokens.borderWidthThin),
        ),
        textStyle: const TextStyle(
          fontFamily: MetroTokens.bodyFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: c.border, width: MetroTokens.borderWidthThin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        ),
        textStyle: const TextStyle(
          fontFamily: MetroTokens.bodyFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      elevation: 0,
      indicatorColor: c.highlight,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        side: BorderSide(color: c.border, width: MetroTokens.borderWidthThin),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: MetroTokens.bodyFont,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: c.ink,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? c.onHighlight : c.inkMuted);
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.highlight,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        side: BorderSide(color: c.border, width: MetroTokens.borderWidthThin),
      ),
      selectedIconTheme: IconThemeData(color: c.onHighlight),
      unselectedIconTheme: IconThemeData(color: c.inkMuted),
      selectedLabelTextStyle: TextStyle(
        fontFamily: MetroTokens.bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: c.ink,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: MetroTokens.bodyFont,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: c.inkMuted,
      ),
    ),
  );
}
