import 'package:material_ui/material_ui.dart';

import '../tokens/altis_tokens.dart';

/// Layer 2 Primitive: >=48dp sweaty-hand metric stepper for rapid <=2-tap gym-floor logging.
class AltisMetricStepper extends StatelessWidget {
  const AltisMetricStepper({
    super.key,
    required this.label,
    required this.valueText,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final String valueText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AltisTokens.spaceSm),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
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
              tooltip: 'Decrease $label',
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
              tooltip: 'Increase $label',
              onPressed: onIncrement,
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}
