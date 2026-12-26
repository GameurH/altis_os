import 'package:material_ui/material_ui.dart';

/// Layer 1: Design Tokens for high-contrast gym-floor readability and sweaty-hand ergonomics.
/// Feature modules and apps must reference these tokens instead of inline hex colors or magic spacing.
abstract final class AltisTokens {
  // High-contrast dark gym-floor palette
  static const Color bgDark = Color(0xFF0B0E11);
  static const Color surfaceDark = Color(0xFF151A21);
  static const Color surfaceElevatedDark = Color(0xFF1F2731);
  static const Color onSurfaceDark = Color(0xFFF4F7FA);
  static const Color onSurfaceMutedDark = Color(0xFF9AA7B5);

  // Daylight / bright studio palette
  static const Color bgLight = Color(0xFFF6F8FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color onSurfaceLight = Color(0xFF0E141B);

  // Semantic accents
  static const Color accentPrimary = Color(0xFF22D3EE);
  static const Color accentSuccess = Color(0xFF22C55E);
  static const Color accentWarning = Color(0xFFF59E0B);
  static const Color accentDanger = Color(0xFFEF4444);

  // Layout & ergonomics
  static const double minTapTarget = 48.0;
  static const double gymActionHeight = 56.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double radiusMd = 12.0;

  /// Tabular numeric style preventing jitter on live timers, loads, and reps.
  static const TextStyle metricValue = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
