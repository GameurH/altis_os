import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/coach_formatting.dart';

/// Live [ScalingResolver] preview panel showing resolved loads, swapped
/// exercises, and automatic [NonMedicalBoundaryBanner] visibility per tier.
class TierPreviewPanel extends StatefulWidget {
  const TierPreviewPanel({
    super.key,
    required this.programController,
    required this.template,
    required this.exerciseNamesById,
    required this.unit,
  });

  final ProgramBuilderController programController;
  final WorkoutTemplate template;
  final Map<String, String> exerciseNamesById;
  final WeightUnit unit;

  @override
  State<TierPreviewPanel> createState() => _TierPreviewPanelState();
}

class _TierPreviewPanelState extends State<TierPreviewPanel> {
  ScalingTier _tier = ScalingTier.rx;
  late final TextEditingController _benchmarkController;

  @override
  void initState() {
    super.initState();
    _benchmarkController = TextEditingController(
      text: widget.unit == WeightUnit.kg ? '100' : '225',
    );
  }

  @override
  void dispose() {
    _benchmarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final parsed1Rm = double.tryParse(_benchmarkController.text.trim());
    final benchmarks = <String, double>{
      if (parsed1Rm != null && parsed1Rm > 0) ...{
        for (final block in widget.template.blocks)
          for (final item in block.items) ...{
            item.exerciseId: parsed1Rm,
            for (final override in item.scalingVariants.values)
              if (override.exerciseId != null) override.exerciseId!: parsed1Rm,
          },
      },
    };

    final resolvedRes = widget.programController.previewActiveDay(
      templateId: widget.template.id,
      tier: _tier,
      unit: widget.unit,
      oneRepMaxByExerciseId: benchmarks,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.builderScalingPreviewHeading,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              children: [
                for (final tier in ScalingTier.values)
                  AltisTierPill(
                    tier: tier,
                    selected: _tier == tier,
                    onTap: () => setState(() => _tier = tier),
                  ),
              ],
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: TextField(
                controller: _benchmarkController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  labelText: l10n.builderSampleBenchmarkLabel(
                    widget.unit.wireValue,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: AltisTokens.spaceMd),
            if (resolvedRes case Err<ResolvedWorkoutTemplate>(:final failure))
              AltisInlineBanner(
                tone: AltisBannerTone.error,
                message: failure.message,
              )
            else if (resolvedRes case Ok<ResolvedWorkoutTemplate>(
              value: final resolved,
            )) ...[
              if (resolved.requiresNonMedicalBoundary) ...[
                const NonMedicalBoundaryBanner(),
                const SizedBox(height: AltisTokens.spaceSm),
              ],
              if (resolved.blocks.isEmpty)
                Text(
                  l10n.builderEmptyDay,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final block in resolved.blocks) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: AltisTokens.spaceSm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AltisTokens.spaceXs,
                          runSpacing: AltisTokens.spaceXs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AltisBlockTypeChip(
                              blockType: block.source.blockType,
                            ),
                            Text(
                              block.source.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AltisTokens.spaceXs),
                        for (final item in block.items)
                          _buildResolvedItemRow(item, l10n, theme),
                      ],
                    ),
                  ),
                ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResolvedItemRow(
    ResolvedBlockItem item,
    AltisLocalizations l10n,
    ThemeData theme,
  ) {
    final name =
        widget.exerciseNamesById[item.effectiveExerciseId] ??
        item.effectiveExerciseId;
    final summary = formatPrescriptionSummary(
      item.effectivePrescription,
      computedTargetLoad: item.computedTargetLoad,
      loadUnit: item.effectiveLoadUnit,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AltisTokens.spaceXs),
      padding: const EdgeInsets.all(AltisTokens.spaceSm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AltisTokens.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AltisTokens.spaceXs,
            runSpacing: AltisTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (item.wasScaled)
                Chip(
                  label: Text(l10n.builderScaledBadge),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: AltisTokens.spaceXs),
          Text(
            summary,
            style: AltisTokens.metricValueCompact.copyWith(fontSize: 15),
          ),
          if (item.requiresBenchmarkForAutoLoad)
            Text(
              l10n.builderBenchmarkRequired,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
