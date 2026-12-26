import 'package:altis_core/altis_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';

/// Layer 2 Primitive: Accessible Program Category badge / selectable pill covering
/// all 5 canonical [ProgramCategory] values with WCAG AA contrast in both themes.
class AltisCategoryBadge extends StatelessWidget {
  const AltisCategoryBadge({
    super.key,
    required this.category,
    this.selected = false,
    this.compact = false,
    this.onTap,
  });

  final ProgramCategory category;
  final bool selected;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n =
        AltisLocalizations.of(context) ??
        lookupAltisLocalizations(const Locale('en'));

    final fullLabel = switch (category) {
      ProgramCategory.strengthHypertrophy => l10n.categoryStrengthHypertrophy,
      ProgramCategory.conditioningHiit => l10n.categoryConditioningHiit,
      ProgramCategory.sportSkill => l10n.categorySportSkill,
      ProgramCategory.mobilityRecovery => l10n.categoryMobilityRecovery,
      ProgramCategory.periodizedHybrid => l10n.categoryPeriodizedHybrid,
    };

    final displayLabel = compact
        ? switch (category) {
            ProgramCategory.strengthHypertrophy => l10n.categoryStrengthShort,
            ProgramCategory.conditioningHiit => l10n.categoryConditioningShort,
            ProgramCategory.sportSkill => l10n.categorySportSkillShort,
            ProgramCategory.mobilityRecovery => l10n.categoryMobilityShort,
            ProgramCategory.periodizedHybrid => l10n.categoryHybridShort,
          }
        : fullLabel;

    final icon = switch (category) {
      ProgramCategory.strengthHypertrophy => Icons.fitness_center,
      ProgramCategory.conditioningHiit => Icons.local_fire_department,
      ProgramCategory.sportSkill => Icons.sports,
      ProgramCategory.mobilityRecovery => Icons.self_improvement,
      ProgramCategory.periodizedHybrid => Icons.layers,
    };

    final accent = switch (category) {
      ProgramCategory.strengthHypertrophy =>
        isDark
            ? AltisTokens.categoryStrengthDark
            : AltisTokens.categoryStrengthLight,
      ProgramCategory.conditioningHiit =>
        isDark
            ? AltisTokens.categoryConditioningDark
            : AltisTokens.categoryConditioningLight,
      ProgramCategory.sportSkill =>
        isDark
            ? AltisTokens.categorySportSkillDark
            : AltisTokens.categorySportSkillLight,
      ProgramCategory.mobilityRecovery =>
        isDark
            ? AltisTokens.categoryMobilityDark
            : AltisTokens.categoryMobilityLight,
      ProgramCategory.periodizedHybrid =>
        isDark
            ? AltisTokens.categoryHybridDark
            : AltisTokens.categoryHybridLight,
    };

    final backgroundColor = selected ? accent : theme.colorScheme.surface;
    final foregroundColor = selected
        ? (isDark ? AltisTokens.onAccentDark : AltisTokens.onAccentLight)
        : accent;

    final badge = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AltisTokens.spaceSm : AltisTokens.spaceMd,
        vertical: AltisTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: accent),
        borderRadius: BorderRadius.circular(AltisTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: AltisTokens.spaceXs),
          Flexible(
            child: Text(
              displayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return Semantics(label: fullLabel, selected: selected, child: badge);
    }

    return Semantics(
      button: true,
      selected: selected,
      label: fullLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AltisTokens.minTapTarget,
          minHeight: AltisTokens.minTapTarget,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AltisTokens.radiusPill),
          child: Center(widthFactor: 1.0, child: badge),
        ),
      ),
    );
  }
}
