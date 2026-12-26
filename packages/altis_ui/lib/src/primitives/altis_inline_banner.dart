import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/altis_localizations.dart';
import '../tokens/altis_tokens.dart';
import 'altis_action_button.dart';

enum AltisBannerTone { info, success, warning, error }

/// Layer 2 Primitive: High-contrast inline status banner for Coach Studio notices,
/// permission scopes, publish confirmations, and optimistic `409 Conflict` recovery.
class AltisInlineBanner extends StatelessWidget {
  const AltisInlineBanner({
    super.key,
    required this.tone,
    required this.message,
    this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction must both be provided or both be null.',
       );

  final AltisBannerTone tone;
  final String message;
  final String? title;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final l10n =
        AltisLocalizations.of(context) ??
        lookupAltisLocalizations(const Locale('en'));

    final (accent, defaultIcon) = switch (tone) {
      AltisBannerTone.info => (
        isDark ? AltisTokens.accentPrimary : AltisTokens.accentPrimaryLight,
        Icons.info_outline,
      ),
      AltisBannerTone.success => (
        isDark ? AltisTokens.accentSuccess : AltisTokens.accentSuccessLight,
        Icons.check_circle_outline,
      ),
      AltisBannerTone.warning => (
        isDark ? AltisTokens.accentWarning : AltisTokens.accentWarningLight,
        Icons.warning_amber_rounded,
      ),
      AltisBannerTone.error => (
        isDark ? AltisTokens.accentDanger : AltisTokens.accentDangerLight,
        Icons.error_outline,
      ),
    };

    final semanticsLabel = title == null ? message : '$title. $message';

    return Semantics(
      container: true,
      liveRegion:
          tone == AltisBannerTone.error || tone == AltisBannerTone.warning,
      label: semanticsLabel,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: accent),
          borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AltisTokens.spaceXs),
              child: Icon(icon ?? defaultIcon, color: accent),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AltisTokens.spaceXs),
                  ],
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: AltisTokens.spaceSm),
                    AltisActionButton(
                      label: actionLabel!,
                      onPressed: onAction,
                      variant: tone == AltisBannerTone.error
                          ? AltisActionVariant.destructive
                          : AltisActionVariant.secondary,
                      compact: true,
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null)
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AltisTokens.minTapTarget,
                  minHeight: AltisTokens.minTapTarget,
                ),
                child: IconButton(
                  tooltip: l10n.actionDismiss,
                  onPressed: onDismiss,
                  icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
