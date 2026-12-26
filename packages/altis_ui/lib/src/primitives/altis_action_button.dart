import 'package:material_ui/material_ui.dart';

import '../tokens/altis_tokens.dart';

enum AltisActionVariant { primary, secondary, destructive }

/// Layer 2 Primitive: High-contrast gym-floor action button enforcing
/// 56dp height by default (48dp when [compact]) and >=48dp minimum width.
class AltisActionButton extends StatelessWidget {
  const AltisActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AltisActionVariant.primary,
    this.icon,
    this.compact = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AltisActionVariant variant;
  final IconData? icon;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final minHeight = compact
        ? AltisTokens.minTapTarget
        : AltisTokens.gymActionHeight;
    final minSize = Size(
      expand ? double.infinity : AltisTokens.minTapTarget,
      minHeight,
    );

    final labelStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
    );

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: AltisTokens.spaceSm),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    return switch (variant) {
      AltisActionVariant.primary => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          textStyle: labelStyle,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: AltisTokens.spaceMd),
        ),
        child: child,
      ),
      AltisActionVariant.secondary => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: minSize,
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          textStyle: labelStyle,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: AltisTokens.spaceMd),
        ),
        child: child,
      ),
      AltisActionVariant.destructive => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          backgroundColor: colorScheme.error,
          foregroundColor: colorScheme.onError,
          textStyle: labelStyle,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: AltisTokens.spaceMd),
        ),
        child: child,
      ),
    };
  }
}
