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
