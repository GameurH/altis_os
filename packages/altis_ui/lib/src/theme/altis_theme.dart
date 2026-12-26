import 'package:material_ui/material_ui.dart';

import '../tokens/altis_tokens.dart';

/// Layer 1/2: High-contrast gym-floor dark theme (default for athlete runner) and studio light theme.
abstract final class AltisTheme {
  static ThemeData dark() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AltisTokens.bgDark,
    colorScheme: const ColorScheme.dark(
      primary: AltisTokens.accentPrimary,
      onPrimary: AltisTokens.onAccentDark,
      secondary: AltisTokens.accentSuccess,
      onSecondary: AltisTokens.onAccentDark,
      error: AltisTokens.accentDanger,
      onError: AltisTokens.onAccentDark,
      surface: AltisTokens.surfaceDark,
      onSurface: AltisTokens.onSurfaceDark,
      surfaceContainerHighest: AltisTokens.surfaceElevatedDark,
      onSurfaceVariant: AltisTokens.onSurfaceMutedDark,
      outline: AltisTokens.borderDark,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: const AppBarTheme(
      backgroundColor: AltisTokens.surfaceDark,
      foregroundColor: AltisTokens.onSurfaceDark,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: AltisTokens.borderDark,
      thickness: 1,
      space: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AltisTokens.surfaceDark,
      indicatorColor: AltisTokens.accentPrimary,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AltisTokens.onAccentDark
              : AltisTokens.onSurfaceMutedDark,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AltisTokens.onSurfaceDark
              : AltisTokens.onSurfaceMutedDark,
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AltisTokens.surfaceDark,
      useIndicator: true,
      indicatorColor: AltisTokens.accentPrimary,
      selectedIconTheme: IconThemeData(color: AltisTokens.onAccentDark),
      unselectedIconTheme: IconThemeData(color: AltisTokens.onSurfaceMutedDark),
      selectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AltisTokens.onSurfaceDark,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AltisTokens.onSurfaceMutedDark,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );

  static ThemeData light() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AltisTokens.bgLight,
    colorScheme: const ColorScheme.light(
      primary: AltisTokens.accentPrimaryLight,
      onPrimary: AltisTokens.onAccentLight,
      secondary: AltisTokens.accentSuccessLight,
      onSecondary: AltisTokens.onAccentLight,
      error: AltisTokens.accentDangerLight,
      onError: AltisTokens.onAccentLight,
      surface: AltisTokens.surfaceLight,
      onSurface: AltisTokens.onSurfaceLight,
      surfaceContainerHighest: AltisTokens.surfaceElevatedLight,
      onSurfaceVariant: AltisTokens.onSurfaceMutedLight,
      outline: AltisTokens.borderLight,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: const AppBarTheme(
      backgroundColor: AltisTokens.surfaceLight,
      foregroundColor: AltisTokens.onSurfaceLight,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: AltisTokens.borderLight,
      thickness: 1,
      space: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AltisTokens.surfaceLight,
      indicatorColor: AltisTokens.accentPrimaryLight,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AltisTokens.onAccentLight
              : AltisTokens.onSurfaceMutedLight,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AltisTokens.onSurfaceLight
              : AltisTokens.onSurfaceMutedLight,
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AltisTokens.surfaceLight,
      useIndicator: true,
      indicatorColor: AltisTokens.accentPrimaryLight,
      selectedIconTheme: IconThemeData(color: AltisTokens.onAccentLight),
      unselectedIconTheme: IconThemeData(
        color: AltisTokens.onSurfaceMutedLight,
      ),
      selectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AltisTokens.onSurfaceLight,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AltisTokens.onSurfaceMutedLight,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(
          AltisTokens.minTapTarget,
          AltisTokens.minTapTarget,
        ),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
  );
}
