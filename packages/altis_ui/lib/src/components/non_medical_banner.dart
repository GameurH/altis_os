import 'package:material_ui/material_ui.dart';

import '../tokens/altis_tokens.dart';

/// Layer 3 Component: Mandatory non-medical coaching boundary banner displayed on
/// Mobility / Recovery tracks (never medical advice, diagnosis, or clinical rehab).
class NonMedicalBoundaryBanner extends StatelessWidget {
  const NonMedicalBoundaryBanner({
    super.key,
    this.message =
        'General athletic mobility & recovery coaching only—not medical advice or clinical rehabilitation. Stop and consult a licensed clinician if you experience sharp or persistent pain.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AltisTokens.spaceMd),
      decoration: BoxDecoration(
        color: AltisTokens.accentWarning.withValues(alpha: 0.14),
        border: Border.all(color: AltisTokens.accentWarning),
        borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AltisTokens.accentWarning),
          const SizedBox(width: AltisTokens.spaceSm),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
