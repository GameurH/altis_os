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
        // Program Category accents (dark)
        (
          'dark catStrength/surface',
          AltisTokens.categoryStrengthDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark catStrength/surfaceElevated',
          AltisTokens.categoryStrengthDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'dark onAccent/catStrength',
          AltisTokens.onAccentDark,
          AltisTokens.categoryStrengthDark,
        ),
        (
          'dark catConditioning/surface',
          AltisTokens.categoryConditioningDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark catConditioning/surfaceElevated',
          AltisTokens.categoryConditioningDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'dark onAccent/catConditioning',
          AltisTokens.onAccentDark,
          AltisTokens.categoryConditioningDark,
        ),
        (
          'dark catSportSkill/surface',
          AltisTokens.categorySportSkillDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark catSportSkill/surfaceElevated',
          AltisTokens.categorySportSkillDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'dark onAccent/catSportSkill',
          AltisTokens.onAccentDark,
          AltisTokens.categorySportSkillDark,
        ),
        (
          'dark catMobility/surface',
          AltisTokens.categoryMobilityDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark catMobility/surfaceElevated',
          AltisTokens.categoryMobilityDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'dark onAccent/catMobility',
          AltisTokens.onAccentDark,
          AltisTokens.categoryMobilityDark,
        ),
        (
          'dark catHybrid/surface',
          AltisTokens.categoryHybridDark,
          AltisTokens.surfaceDark,
        ),
        (
          'dark catHybrid/surfaceElevated',
          AltisTokens.categoryHybridDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'dark onAccent/catHybrid',
          AltisTokens.onAccentDark,
          AltisTokens.categoryHybridDark,
        ),
        // Program Category accents (light)
        (
          'light catStrength/surface',
          AltisTokens.categoryStrengthLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light catStrength/surfaceElevated',
          AltisTokens.categoryStrengthLight,
          AltisTokens.surfaceElevatedLight,
        ),
        (
          'light onAccent/catStrength',
          AltisTokens.onAccentLight,
          AltisTokens.categoryStrengthLight,
        ),
        (
          'light catConditioning/surface',
          AltisTokens.categoryConditioningLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light catConditioning/surfaceElevated',
          AltisTokens.categoryConditioningLight,
          AltisTokens.surfaceElevatedLight,
        ),
        (
          'light onAccent/catConditioning',
          AltisTokens.onAccentLight,
          AltisTokens.categoryConditioningLight,
        ),
        (
          'light catSportSkill/surface',
          AltisTokens.categorySportSkillLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light catSportSkill/surfaceElevated',
          AltisTokens.categorySportSkillLight,
          AltisTokens.surfaceElevatedLight,
        ),
        (
          'light onAccent/catSportSkill',
          AltisTokens.onAccentLight,
          AltisTokens.categorySportSkillLight,
        ),
        (
          'light catMobility/surface',
          AltisTokens.categoryMobilityLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light catMobility/surfaceElevated',
          AltisTokens.categoryMobilityLight,
          AltisTokens.surfaceElevatedLight,
        ),
        (
          'light onAccent/catMobility',
          AltisTokens.onAccentLight,
          AltisTokens.categoryMobilityLight,
        ),
        (
          'light catHybrid/surface',
          AltisTokens.categoryHybridLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light catHybrid/surfaceElevated',
          AltisTokens.categoryHybridLight,
          AltisTokens.surfaceElevatedLight,
        ),
        (
          'light onAccent/catHybrid',
          AltisTokens.onAccentLight,
          AltisTokens.categoryHybridLight,
        ),
        // Unselected block type chip surface contrast
        (
          'dark onSurface/surfaceElevated',
          AltisTokens.onSurfaceDark,
          AltisTokens.surfaceElevatedDark,
        ),
        (
          'light onSurface/surfaceElevated',
          AltisTokens.onSurfaceLight,
          AltisTokens.surfaceElevatedLight,
        ),
        // Semantic inline banner accents on solid surface
        (
          'dark bannerInfo/surface',
          AltisTokens.accentPrimary,
          AltisTokens.surfaceDark,
        ),
        (
          'dark bannerSuccess/surface',
          AltisTokens.accentSuccess,
          AltisTokens.surfaceDark,
        ),
        (
          'dark bannerWarning/surface',
          AltisTokens.accentWarning,
          AltisTokens.surfaceDark,
        ),
        (
          'dark bannerError/surface',
          AltisTokens.accentDanger,
          AltisTokens.surfaceDark,
        ),
        (
          'light bannerInfo/surface',
          AltisTokens.accentPrimaryLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light bannerSuccess/surface',
          AltisTokens.accentSuccessLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light bannerWarning/surface',
          AltisTokens.accentWarningLight,
          AltisTokens.surfaceLight,
        ),
        (
          'light bannerError/surface',
          AltisTokens.accentDangerLight,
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

      // Navigation rail & bar themes (dark and light)
      final darkRail = AltisTheme.dark().navigationRailTheme;
      final darkBar = AltisTheme.dark().navigationBarTheme;
      expect(
        AltisTokens.contrastRatio(
          darkRail.selectedIconTheme!.color!,
          darkRail.indicatorColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          darkRail.unselectedIconTheme!.color!,
          darkRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          darkRail.selectedLabelTextStyle!.color!,
          darkRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          darkRail.unselectedLabelTextStyle!.color!,
          darkRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          darkBar.iconTheme!.resolve({WidgetState.selected})!.color!,
          darkBar.indicatorColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          darkBar.labelTextStyle!.resolve({WidgetState.selected})!.color!,
          darkBar.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );

      final lightRail = AltisTheme.light().navigationRailTheme;
      final lightBar = AltisTheme.light().navigationBarTheme;
      expect(
        AltisTokens.contrastRatio(
          lightRail.selectedIconTheme!.color!,
          lightRail.indicatorColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          lightRail.unselectedIconTheme!.color!,
          lightRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          lightRail.selectedLabelTextStyle!.color!,
          lightRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          lightRail.unselectedLabelTextStyle!.color!,
          lightRail.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          lightBar.iconTheme!.resolve({WidgetState.selected})!.color!,
          lightBar.indicatorColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AltisTokens.contrastRatio(
          lightBar.labelTextStyle!.resolve({WidgetState.selected})!.color!,
          lightBar.backgroundColor!,
        ),
        greaterThanOrEqualTo(4.5),
      );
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
      expect(l10n.rosterMemberCount(0), 'No members');
      expect(l10n.rosterMemberCount(1), '1 member');
      expect(l10n.rosterMemberCount(8), '8 members');
      expect(l10n.rosterGroupCount(0), 'No Training Groups');
      expect(l10n.rosterGroupCount(1), '1 Training Group');
      expect(l10n.rosterGroupCount(3), '3 Training Groups');
      expect(l10n.builderBlockCount(0), 'No blocks');
      expect(l10n.builderBlockCount(1), '1 block');
      expect(l10n.builderBlockCount(5), '5 blocks');
      expect(l10n.publishSummaryTemplates(1), '1 Workout Template');
      expect(l10n.publishSummaryTemplates(5), '5 Workout Templates');
      expect(l10n.publishSummaryGroups(1), '1 Training Group');
      expect(l10n.publishSummaryGroups(2), '2 Training Groups');
      expect(l10n.programVersionLabel(3), 'v3');
      expect(l10n.weekBuilderTitle(2), 'Week 2');
      expect(l10n.weekPhaseLabel('Intensification'), 'Phase: Intensification');
      expect(l10n.weekDeloadLabel(85), 'Deload 85%');
      expect(
        l10n.publishSuccessMessage(
          l10n.publishSummaryTemplates(5),
          l10n.publishSummaryGroups(2),
          4,
        ),
        'Published 5 Workout Templates to 2 Training Groups (v4).',
      );
    });
  });

  group('Coach Studio Layer 2/3 components', () {
    testWidgets(
      'AltisCategoryBadge renders all categories, enforces >=48dp tap targets, and avoids overflow',
      (tester) async {
        for (final theme in [AltisTheme.dark(), AltisTheme.light()]) {
          var selected = ProgramCategory.strengthHypertrophy;
          await tester.pumpWidget(
            _wrapWithL10n(
              StatefulBuilder(
                builder: (context, setState) => SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final category in ProgramCategory.values)
                        AltisCategoryBadge(
                          category: category,
                          selected: selected == category,
                          onTap: () => setState(() => selected = category),
                        ),
                      for (final category in ProgramCategory.values)
                        AltisCategoryBadge(category: category, compact: true),
                    ],
                  ),
                ),
              ),
              theme: theme,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Strength & Hypertrophy'), findsOneWidget);
          expect(find.text('Conditioning / HIIT'), findsOneWidget);
          expect(find.text('Sport & Skill'), findsOneWidget);
          expect(find.text('Mobility & Recovery'), findsOneWidget);
          expect(find.text('Periodized Hybrid'), findsOneWidget);
          expect(find.text('Strength'), findsOneWidget);
          expect(find.text('HIIT'), findsOneWidget);
          expect(find.text('Skill'), findsOneWidget);
          expect(find.text('Mobility'), findsOneWidget);
          expect(find.text('Hybrid'), findsOneWidget);

          final badgeSize = tester.getSize(
            find.byType(AltisCategoryBadge).first,
          );
          expect(
            badgeSize.width,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );
          expect(
            badgeSize.height,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );

          await tester.tap(find.text('Mobility & Recovery'));
          await tester.pump();
          expect(selected, ProgramCategory.mobilityRecovery);
        }

        // Narrow viewport + enlarged text scaler produces zero overflow
        await tester.pumpWidget(
          MaterialApp(
            theme: AltisTheme.dark(),
            localizationsDelegates: AltisLocalizations.localizationsDelegates,
            supportedLocales: AltisLocalizations.supportedLocales,
            home: const Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: SizedBox(
                  width: 140,
                  child: AltisCategoryBadge(
                    category: ProgramCategory.strengthHypertrophy,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Renders cleanly without localization delegates wired
        await tester.pumpWidget(
          MaterialApp(
            theme: AltisTheme.light(),
            home: const Scaffold(
              body: AltisCategoryBadge(
                category: ProgramCategory.periodizedHybrid,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Periodized Hybrid'), findsOneWidget);
      },
    );

    testWidgets(
      'AltisBlockTypeChip renders all 10 block types, enforces >=48dp tap targets, and avoids overflow',
      (tester) async {
        for (final theme in [AltisTheme.dark(), AltisTheme.light()]) {
          var selected = BlockType.straightSets;
          await tester.pumpWidget(
            _wrapWithL10n(
              StatefulBuilder(
                builder: (context, setState) => Wrap(
                  spacing: AltisTokens.spaceXs,
                  runSpacing: AltisTokens.spaceXs,
                  children: [
                    for (final blockType in BlockType.values)
                      AltisBlockTypeChip(
                        blockType: blockType,
                        selected: selected == blockType,
                        onTap: () => setState(() => selected = blockType),
                      ),
                  ],
                ),
              ),
              theme: theme,
            ),
          );
          await tester.pumpAndSettle();

          for (final label in [
            'Straight Sets',
            'Superset',
            'Circuit',
            'EMOM',
            'AMRAP',
            'For Time',
            'Interval',
            'Skill Drill',
            'Mobility Flow',
            'Benchmark Test',
          ]) {
            expect(find.text(label), findsOneWidget);
          }

          final chipSize = tester.getSize(
            find.byType(AltisBlockTypeChip).first,
          );
          expect(
            chipSize.width,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );
          expect(
            chipSize.height,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );

          await tester.tap(find.text('EMOM'));
          await tester.pump();
          expect(selected, BlockType.emom);
        }

        // Narrow viewport + enlarged text scaler produces zero overflow
        await tester.pumpWidget(
          MaterialApp(
            theme: AltisTheme.dark(),
            localizationsDelegates: AltisLocalizations.localizationsDelegates,
            supportedLocales: AltisLocalizations.supportedLocales,
            home: const Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.4)),
                child: SizedBox(
                  width: 130,
                  child: AltisBlockTypeChip(blockType: BlockType.benchmarkTest),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AltisInlineBanner renders all tones, enforces >=48dp actions, and avoids narrow overflow',
      (tester) async {
        for (final theme in [AltisTheme.dark(), AltisTheme.light()]) {
          var actionCalls = 0;
          var dismissCalls = 0;
          await tester.pumpWidget(
            _wrapWithL10n(
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final tone in AltisBannerTone.values)
                      AltisInlineBanner(
                        tone: tone,
                        title: 'Notice ${tone.name}',
                        message: 'Status message for ${tone.name}.',
                        actionLabel: 'Refresh & Retry',
                        onAction: () => actionCalls += 1,
                        onDismiss: () => dismissCalls += 1,
                      ),
                  ],
                ),
              ),
              theme: theme,
            ),
          );
          await tester.pumpAndSettle();

          final actionBtnSize = tester.getSize(
            find.widgetWithText(OutlinedButton, 'Refresh & Retry').first,
          );
          expect(
            actionBtnSize.height,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );

          final dismissBtnSize = tester.getSize(
            find.byTooltip('Dismiss').first,
          );
          expect(
            dismissBtnSize.width,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );
          expect(
            dismissBtnSize.height,
            greaterThanOrEqualTo(AltisTokens.minTapTarget),
          );

          await tester.tap(
            find.widgetWithText(OutlinedButton, 'Refresh & Retry').first,
          );
          await tester.tap(find.byTooltip('Dismiss').first);
          await tester.pump();
          expect(actionCalls, 1);
          expect(dismissCalls, 1);
        }

        // Narrow 320dp width with long conflict copy
        await tester.pumpWidget(
          MaterialApp(
            theme: AltisTheme.light(),
            localizationsDelegates: AltisLocalizations.localizationsDelegates,
            supportedLocales: AltisLocalizations.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 320,
                child: AltisInlineBanner(
                  tone: AltisBannerTone.error,
                  title: 'Version Conflict',
                  message:
                      'Another coach updated this program since you opened it. Refresh to load the latest version before retrying.',
                  actionLabel: 'Refresh & Retry',
                  onAction: () {},
                  onDismiss: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'AltisAdaptiveShell.layoutForWidth respects canonical breakpoints',
      () {
        expect(
          AltisAdaptiveShell.layoutForWidth(375),
          AltisShellLayout.compact,
        );
        expect(
          AltisAdaptiveShell.layoutForWidth(599.9),
          AltisShellLayout.compact,
        );
        expect(AltisAdaptiveShell.layoutForWidth(600), AltisShellLayout.medium);
        expect(
          AltisAdaptiveShell.layoutForWidth(1023.9),
          AltisShellLayout.medium,
        );
        expect(
          AltisAdaptiveShell.layoutForWidth(1024),
          AltisShellLayout.expanded,
        );
        expect(
          AltisAdaptiveShell.layoutForWidth(1440),
          AltisShellLayout.expanded,
        );
      },
    );

    testWidgets(
      'AltisAdaptiveShell switches cleanly across compact, medium, and expanded widths',
      (tester) async {
        addTearDown(tester.view.reset);

        const destinations = [
          AltisNavDestination(
            label: 'Roster',
            icon: Icons.groups_outlined,
            selectedIcon: Icons.groups,
          ),
          AltisNavDestination(
            label: 'Exercises',
            icon: Icons.fitness_center_outlined,
            selectedIcon: Icons.fitness_center,
          ),
          AltisNavDestination(
            label: 'Programs',
            icon: Icons.calendar_view_week_outlined,
            selectedIcon: Icons.calendar_view_week,
          ),
        ];

        Widget buildShell(
          ThemeData theme,
          ValueChanged<int> onChanged,
        ) => MaterialApp(
          theme: theme,
          localizationsDelegates: AltisLocalizations.localizationsDelegates,
          supportedLocales: AltisLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) {
              var index = 0;
              return StatefulBuilder(
                builder: (context, innerSetState) => AltisAdaptiveShell(
                  title: 'ALTIS Coach Studio',
                  subtitle: 'Multi-Category Polymorphic Programming',
                  destinations: destinations,
                  selectedIndex: index,
                  onDestinationSelected: (next) {
                    innerSetState(() => index = next);
                    onChanged(next);
                  },
                  actions: [
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: () {},
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                  banner: const AltisInlineBanner(
                    tone: AltisBannerTone.info,
                    message:
                        'Group Coach view: you can edit drafts and Training Groups assigned to you.',
                  ),
                  railLeading: const Icon(Icons.shield_outlined),
                  railTrailing: const Icon(Icons.settings_outlined),
                  body: Center(child: Text('Tab $index')),
                ),
              );
            },
          ),
        );

        for (final theme in [AltisTheme.dark(), AltisTheme.light()]) {
          // Compact: bottom NavigationBar
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = const Size(390, 844);
          var lastSelected = -1;
          await tester.pumpWidget(buildShell(theme, (i) => lastSelected = i));
          await tester.pumpAndSettle();
          expect(find.byType(NavigationBar), findsOneWidget);
          expect(find.byType(NavigationRail), findsNothing);
          await tester.tap(find.text('Exercises'));
          await tester.pumpAndSettle();
          expect(lastSelected, 1);
          expect(find.text('Tab 1'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Medium: collapsed NavigationRail with all labels
          tester.view.physicalSize = const Size(800, 900);
          await tester.pumpWidget(buildShell(theme, (i) => lastSelected = i));
          await tester.pumpAndSettle();
          expect(find.byType(NavigationBar), findsNothing);
          final mediumRail = tester.widget<NavigationRail>(
            find.byType(NavigationRail),
          );
          expect(mediumRail.extended, isFalse);
          expect(mediumRail.labelType, NavigationRailLabelType.all);
          await tester.tap(find.text('Programs'));
          await tester.pumpAndSettle();
          expect(lastSelected, 2);
          expect(find.text('Tab 2'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Expanded: extended NavigationRail with labelType.none
          tester.view.physicalSize = const Size(1280, 900);
          await tester.pumpWidget(buildShell(theme, (i) => lastSelected = i));
          await tester.pumpAndSettle();
          expect(find.byType(NavigationBar), findsNothing);
          final expandedRail = tester.widget<NavigationRail>(
            find.byType(NavigationRail),
          );
          expect(expandedRail.extended, isTrue);
          expect(expandedRail.labelType, NavigationRailLabelType.none);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
