import 'package:altis_core/altis_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';

/// Layer 2 Primitive: Accessible Workout Block type chip covering all 10
/// canonical [BlockType] values for polymorphic Coach Studio authoring.
class AltisBlockTypeChip extends StatelessWidget {
  const AltisBlockTypeChip({
    super.key,
    required this.blockType,
    this.selected = false,
    this.onTap,
  });

  final BlockType blockType;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n =
        AltisLocalizations.of(context) ??
        lookupAltisLocalizations(const Locale('en'));

    final label = switch (blockType) {
      BlockType.straightSets => l10n.blockTypeStraightSets,
      BlockType.superset => l10n.blockTypeSuperset,
      BlockType.circuit => l10n.blockTypeCircuit,
      BlockType.emom => l10n.blockTypeEmom,
      BlockType.amrap => l10n.blockTypeAmrap,
      BlockType.forTime => l10n.blockTypeForTime,
      BlockType.interval => l10n.blockTypeInterval,
      BlockType.skillDrill => l10n.blockTypeSkillDrill,
      BlockType.mobilityFlow => l10n.blockTypeMobilityFlow,
      BlockType.benchmarkTest => l10n.blockTypeBenchmarkTest,
    };

    final icon = switch (blockType) {
      BlockType.straightSets => Icons.view_stream,
      BlockType.superset => Icons.swap_vert,
      BlockType.circuit => Icons.loop,
      BlockType.emom => Icons.av_timer,
      BlockType.amrap => Icons.all_inclusive,
      BlockType.forTime => Icons.timer,
      BlockType.interval => Icons.bolt,
      BlockType.skillDrill => Icons.track_changes,
      BlockType.mobilityFlow => Icons.self_improvement,
      BlockType.benchmarkTest => Icons.emoji_events,
    };

    final backgroundColor = selected
        ? colorScheme.primary
        : colorScheme.surfaceContainerHighest;
    final borderColor = selected ? colorScheme.primary : colorScheme.outline;
    final foregroundColor = selected
        ? colorScheme.onPrimary
        : colorScheme.onSurface;

    final chip = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AltisTokens.spaceMd,
        vertical: AltisTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(AltisTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: AltisTokens.spaceXs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return Semantics(label: label, selected: selected, child: chip);
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AltisTokens.minTapTarget,
          minHeight: AltisTokens.minTapTarget,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AltisTokens.radiusSm),
          child: Center(widthFactor: 1.0, child: chip),
        ),
      ),
    );
  }
}
