import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';

/// Layer 2 Primitive: >=48dp sweaty-hand metric stepper for rapid <=2-tap gym-floor logging.
class AltisMetricStepper extends StatelessWidget {
  const AltisMetricStepper({
    super.key,
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
    this.decrementTooltip,
    this.incrementTooltip,
  });

  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final String? decrementTooltip;
  final String? incrementTooltip;

  @override
  Widget build(BuildContext context) {
    final l10n = AltisLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedDecrement =
        decrementTooltip ?? l10n?.metricDecrease(label) ?? 'Decrease $label';
    final resolvedIncrement =
        incrementTooltip ?? l10n?.metricIncrease(label) ?? 'Increase $label';

    return Container(
      padding: const EdgeInsets.all(AltisTokens.spaceSm),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline),
        borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AltisTokens.minTapTarget,
              minHeight: AltisTokens.minTapTarget,
            ),
            child: IconButton(
              tooltip: resolvedDecrement,
              onPressed: onDecrement,
              icon: const Icon(Icons.remove),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AltisTokens.spaceMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                Text(valueText, style: AltisTokens.metricValue),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AltisTokens.minTapTarget,
              minHeight: AltisTokens.minTapTarget,
            ),
            child: IconButton(
              tooltip: resolvedIncrement,
              onPressed: onIncrement,
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}
