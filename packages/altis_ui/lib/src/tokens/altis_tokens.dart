import 'dart:math' as math;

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
  static const Color borderDark = Color(0xFF2D3748);

  // Daylight / bright studio palette
  static const Color bgLight = Color(0xFFF6F8FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFEEF2F6);
  static const Color onSurfaceLight = Color(0xFF0E141B);
  static const Color onSurfaceMutedLight = Color(0xFF475569);
  static const Color borderLight = Color(0xFFCBD5E1);

  // Semantic accents (dark theme default)
  static const Color accentPrimary = Color(0xFF22D3EE);
  static const Color accentSuccess = Color(0xFF22C55E);
  static const Color accentWarning = Color(0xFFF59E0B);
  static const Color accentDanger = Color(0xFFEF4444);

  // Semantic accents tuned for WCAG AA contrast on light studio surfaces
  static const Color accentPrimaryLight = Color(0xFF0E7490);
  static const Color accentSuccessLight = Color(0xFF15803D);
  static const Color accentWarningLight = Color(0xFFB45309);
  static const Color accentDangerLight = Color(0xFFB91C1C);

  // High-contrast foreground inks placed on filled accents
  static const Color onAccentDark = Color(0xFF081018);
  static const Color onAccentLight = Color(0xFFFFFFFF);

  // Scaling Tier accents
  static const Color tierRxDark = Color(0xFF22D3EE);
  static const Color tierRxLight = Color(0xFF0E7490);
  static const Color tierPerformanceDark = Color(0xFF4ADE80);
  static const Color tierPerformanceLight = Color(0xFF15803D);
  static const Color tierFoundationsDark = Color(0xFFFBBF24);
  static const Color tierFoundationsLight = Color(0xFFB45309);

  // Program Category accents (WCAG AA >=4.5:1 on surface/surfaceElevated & filled)
  static const Color categoryStrengthDark = Color(0xFF38BDF8);
  static const Color categoryStrengthLight = Color(0xFF0369A1);
  static const Color categoryConditioningDark = Color(0xFFFB923C);
  static const Color categoryConditioningLight = Color(0xFF9A3412);
  static const Color categorySportSkillDark = Color(0xFFC084FC);
  static const Color categorySportSkillLight = Color(0xFF7E22CE);
  static const Color categoryMobilityDark = Color(0xFF34D399);
  static const Color categoryMobilityLight = Color(0xFF047857);
  static const Color categoryHybridDark = Color(0xFFF472B6);
  static const Color categoryHybridLight = Color(0xFFBE185D);

  // Layout & ergonomics
  static const double minTapTarget = 48.0;
  static const double gymActionHeight = 56.0;
  static const double breakpointCompact = 600.0;
  static const double breakpointExpanded = 1024.0;
  static const double railMinWidth = 72.0;
  static const double railExtendedWidth = 228.0;
  static const double maxContentWidth = 1280.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusPill = 999.0;

  /// Tabular numeric style preventing jitter on live timers, loads, and reps.
  static const TextStyle metricValue = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Compact tabular numeric style for dense rows and summaries.
  static const TextStyle metricValueCompact = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Large tabular numeral display style for rest, EMOM, AMRAP, and interval clocks.
  static const TextStyle timerDisplay = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w800,
    height: 1.05,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// WCAG 2.1 contrast ratio between [foreground] and [background] (1.0–21.0).
  static double contrastRatio(Color foreground, Color background) {
    final l1 = foreground.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }
}
