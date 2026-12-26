import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';

/// Layer 3 Component: Mandatory non-medical coaching boundary banner displayed on
/// Mobility / Recovery tracks (never medical advice, diagnosis, or clinical rehab).
class NonMedicalBoundaryBanner extends StatelessWidget {
  const NonMedicalBoundaryBanner({super.key, this.message});

  static const String _defaultMessage =
      'General athletic mobility & recovery coaching only—not medical advice or clinical rehabilitation. Stop and consult a licensed clinician if you experience sharp or persistent pain.';

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warningColor = theme.brightness == Brightness.dark
        ? AltisTokens.accentWarning
        : AltisTokens.accentWarningLight;
    final resolvedMessage =
        message ??
        AltisLocalizations.of(context)?.nonMedicalDisclaimer ??
        _defaultMessage;

    return Semantics(
      container: true,
      label: resolvedMessage,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        decoration: BoxDecoration(
          color: warningColor.withValues(alpha: 0.14),
          border: Border.all(color: warningColor),
          borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: warningColor),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: Text(resolvedMessage, style: theme.textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}
