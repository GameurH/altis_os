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
      secondary: AltisTokens.accentSuccess,
      error: AltisTokens.accentDanger,
      surface: AltisTokens.surfaceDark,
      onSurface: AltisTokens.onSurfaceDark,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );

  static ThemeData light() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AltisTokens.bgLight,
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF0E7490),
      secondary: Color(0xFF15803D),
      error: AltisTokens.accentDanger,
      surface: AltisTokens.surfaceLight,
      onSurface: AltisTokens.onSurfaceLight,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
