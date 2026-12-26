import 'package:altis_core/altis_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';

/// Layer 2 Primitive: Scaling Tier badge / selectable pill (`rx`, `performance`, `foundations`).
///
/// Enforces >=48×48dp touch targets when interactive and WCAG AA contrast in both themes.
class AltisTierPill extends StatelessWidget {
  const AltisTierPill({
    super.key,
    required this.tier,
    this.selected = false,
    this.onTap,
  });

  final ScalingTier tier;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AltisLocalizations.of(context);

    final label = switch (tier) {
      ScalingTier.rx => l10n?.tierRx ?? 'RX',
      ScalingTier.performance => l10n?.tierPerformance ?? 'Performance',
      ScalingTier.foundations => l10n?.tierFoundations ?? 'Foundations',
    };

    final accent = switch (tier) {
      ScalingTier.rx =>
        isDark ? AltisTokens.tierRxDark : AltisTokens.tierRxLight,
      ScalingTier.performance =>
        isDark
            ? AltisTokens.tierPerformanceDark
            : AltisTokens.tierPerformanceLight,
      ScalingTier.foundations =>
        isDark
            ? AltisTokens.tierFoundationsDark
            : AltisTokens.tierFoundationsLight,
    };

    final backgroundColor = selected ? accent : theme.colorScheme.surface;
    final foregroundColor = selected
        ? (isDark ? AltisTokens.onAccentDark : AltisTokens.onAccentLight)
        : accent;

    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AltisTokens.spaceMd,
        vertical: AltisTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: accent),
        borderRadius: BorderRadius.circular(AltisTokens.radiusPill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelMedium?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (onTap == null) {
      return Semantics(label: label, selected: selected, child: pill);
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
          borderRadius: BorderRadius.circular(AltisTokens.radiusPill),
          child: Center(widthFactor: 1.0, child: pill),
        ),
      ),
    );
  }
}
