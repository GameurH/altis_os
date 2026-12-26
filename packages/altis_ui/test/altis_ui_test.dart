import 'package:altis_core/altis_core.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapWithL10n(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AltisTheme.dark(),
  localizationsDelegates: AltisLocalizations.localizationsDelegates,
  supportedLocales: AltisLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('AltisTokens contrast & tabular typography', () {
    test('tabular figures are enabled on all numeric styles', () {
      for (final style in [
        AltisTokens.metricValue,
        AltisTokens.metricValueCompact,
        AltisTokens.timerDisplay,
      ]) {
        expect(
          style.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
    });

    test('WCAG AA (>=4.5:1) holds for dark and light semantic pairs', () {
      final pairs = <(String, Color, Color)>[
        // Dark theme pairs
        ('dark onSurface/bg', AltisTokens.onSurfaceDark, AltisTokens.bgDark),
        (
          'dark onSurface/surface',
          AltisTokens.onSurfaceDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark muted/surface',
          AltisTokens.onSurfaceMutedDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark onAccent/primary',
          AltisTokens.onAccentDark,
          AltisTokens.accentPrimary,
        ),
        (
          'dark onAccent/success',
          AltisTokens.onAccentDark,
          AltisTokens.accentSuccess,
        ),
        (
          'dark onAccent/warning',
          AltisTokens.onAccentDark,
          AltisTokens.accentWarning,
        ),
        (
          'dark onAccent/danger',
          AltisTokens.onAccentDark,
          AltisTokens.accentDanger,
        ),
        (
          'dark tierRx/surface',
          AltisTokens.tierRxDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark tierPerf/surface',
          AltisTokens.tierPerformanceDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark tierFound/surface',
          AltisTokens.tierFoundationsDark,
          AltisTokens.surfaceDark,
        ),
        // Light theme pairs
        ('light onSurface/bg', AltisTokens.onSurfaceLight, AltisTokens.bgLight),
        (
          'light onSurface/surface',
          AltisTokens.onSurfaceLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light muted/surface',
          AltisTokens.onSurfaceMutedLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light onAccent/primary',
          AltisTokens.onAccentLight,
          AltisTokens.accentPrimaryLight,
        ),
        (
          'light onAccent/success',
          AltisTokens.onAccentLight,
          AltisTokens.accentSuccessLight,
        ),
        (
          'light onAccent/warning',
          AltisTokens.onAccentLight,
          AltisTokens.accentWarningLight,
        ),
        (
          'light onAccent/danger',
          AltisTokens.onAccentLight,
          AltisTokens.accentDangerLight,
        ),
        (
          'light tierRx/surface',
          AltisTokens.tierRxLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light tierPerf/surface',
          AltisTokens.tierPerformanceLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light tierFound/surface',
          AltisTokens.tierFoundationsLight,
          AltisTokens.surfaceLight,
        ),
      ];

      for (final (name, fg, bg) in pairs) {
        final ratio = AltisTokens.contrastRatio(fg, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$name contrast ratio was ${ratio.toStringAsFixed(2)}',
        );
      }
    });
  });

  group('Layer 2 primitives', () {
    testWidgets(
      'AltisMetricStepper enforces >=48dp tap targets and callbacks',
      (tester) async {
        var count = 100;
        await tester.pumpWidget(
          _wrapWithL10n(
            StatefulBuilder(
              builder: (context, setState) => AltisMetricStepper(
                label: 'Load (kg)',
                valueText: '$count',
                onDecrement: () => setState(() => count -= 5),
                onIncrement: () => setState(() => count += 5),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final decSize = tester.getSize(find.byTooltip('Decrease Load (kg)'));
        final incSize = tester.getSize(find.byTooltip('Increase Load (kg)'));
        expect(decSize.width, greaterThanOrEqualTo(AltisTokens.minTapTarget));
        expect(decSize.height, greaterThanOrEqualTo(AltisTokens.minTapTarget));
        expect(incSize.width, greaterThanOrEqualTo(AltisTokens.minTapTarget));
        expect(incSize.height, greaterThanOrEqualTo(AltisTokens.minTapTarget));

        await tester.tap(find.byTooltip('Increase Load (kg)'));
        await tester.pump();
        expect(find.text('105'), findsOneWidget);

        await tester.tap(find.byTooltip('Decrease Load (kg)'));
        await tester.pump();
        expect(find.text('100'), findsOneWidget);
      },
    );

    testWidgets('AltisTierPill renders all tiers and supports selection', (
      tester,
    ) async {
      var selected = ScalingTier.performance;
      await tester.pumpWidget(
        _wrapWithL10n(
          StatefulBuilder(
            builder: (context, setState) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final tier in ScalingTier.values)
                  AltisTierPill(
                    tier: tier,
                    selected: selected == tier,
                    onTap: () => setState(() => selected = tier),
                  ),
              ],
            ),
          ),
          theme: AltisTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('RX'), findsOneWidget);
      expect(find.text('Performance'), findsOneWidget);
      expect(find.text('Foundations'), findsOneWidget);

      final pillSize = tester.getSize(find.byType(AltisTierPill).first);
      expect(pillSize.width, greaterThanOrEqualTo(AltisTokens.minTapTarget));
      expect(pillSize.height, greaterThanOrEqualTo(AltisTokens.minTapTarget));

      await tester.tap(find.text('Foundations'));
      await tester.pump();
      expect(selected, ScalingTier.foundations);
    });

    testWidgets('AltisActionButton enforces 56dp/48dp bounds and variants', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrapWithL10n(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AltisActionButton(
                label: 'Log Set',
                icon: Icons.check,
                onPressed: () => taps += 1,
              ),
              AltisActionButton(
                label: 'Compact',
                variant: AltisActionVariant.secondary,
                compact: true,
                onPressed: () => taps += 10,
              ),
              const AltisActionButton(
                label: 'Disabled',
                variant: AltisActionVariant.destructive,
                onPressed: null,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final primarySize = tester.getSize(
        find.widgetWithText(FilledButton, 'Log Set'),
      );
      expect(
        primarySize.height,
        greaterThanOrEqualTo(AltisTokens.gymActionHeight),
      );
      expect(primarySize.width, greaterThanOrEqualTo(AltisTokens.minTapTarget));

      final compactSize = tester.getSize(
        find.widgetWithText(OutlinedButton, 'Compact'),
      );
      expect(
        compactSize.height,
        greaterThanOrEqualTo(AltisTokens.minTapTarget),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.tap(find.text('Log Set'));
      await tester.tap(find.text('Compact'));
      await tester.tap(find.text('Disabled'));
      await tester.pump();
      expect(taps, 11);
    });
  });

  group('Layer 3 banner & localization', () {
    testWidgets(
      'NonMedicalBoundaryBanner renders localized copy and custom override',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithL10n(
            const NonMedicalBoundaryBanner(),
            theme: AltisTheme.dark(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('not medical advice'), findsOneWidget);

        await tester.pumpWidget(
          _wrapWithL10n(
            const NonMedicalBoundaryBanner(message: 'Custom safety notice.'),
            theme: AltisTheme.light(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Custom safety notice.'), findsOneWidget);
      },
    );

    testWidgets('AltisLocalizations handles ICU pluralization', (tester) async {
      late AltisLocalizations l10n;
      await tester.pumpWidget(
        _wrapWithL10n(
          Builder(
            builder: (context) {
              l10n = AltisLocalizations.of(context)!;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(l10n.syncStatusOfflineQueued(1), '1 set queued offline');
      expect(l10n.syncStatusOfflineQueued(3), '3 sets queued offline');
      expect(l10n.setCountLabel(1), '1 set');
      expect(l10n.setCountLabel(4), '4 sets');
      expect(l10n.roundCountLabel(1), '1 round');
      expect(l10n.roundCountLabel(12), '12 rounds');
    });
  });
}
