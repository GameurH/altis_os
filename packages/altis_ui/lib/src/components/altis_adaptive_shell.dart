import 'package:material_ui/material_ui.dart';

import '../tokens/altis_tokens.dart';

enum AltisShellLayout { compact, medium, expanded }

/// Navigation item descriptor consumed by [AltisAdaptiveShell].
@immutable
final class AltisNavDestination {
  const AltisNavDestination({
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final String? tooltip;
}

/// Layer 3 Component: Responsive Coach Studio shell switching between bottom
/// [NavigationBar] (compact), collapsed [NavigationRail] (medium), and extended
/// [NavigationRail] (expanded) strictly at [AltisTokens] breakpoints.
class AltisAdaptiveShell extends StatelessWidget {
  const AltisAdaptiveShell({
    super.key,
    required this.title,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.subtitle,
    this.actions = const <Widget>[],
    this.banner,
    this.floatingActionButton,
    this.railLeading,
    this.railTrailing,
  }) : assert(destinations.length >= 2),
       assert(selectedIndex >= 0 && selectedIndex < destinations.length);

  final String title;
  final String? subtitle;
  final List<AltisNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> actions;
  final Widget? banner;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? railLeading;
  final Widget? railTrailing;

  /// Resolves the canonical shell breakpoint for the available logical width.
  static AltisShellLayout layoutForWidth(double width) {
    if (width >= AltisTokens.breakpointExpanded) {
      return AltisShellLayout.expanded;
    }
    if (width >= AltisTokens.breakpointCompact) {
      return AltisShellLayout.medium;
    }
    return AltisShellLayout.compact;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = layoutForWidth(constraints.maxWidth);
        final isExpanded = layout == AltisShellLayout.expanded;

        final appBarTitle = subtitle == null
            ? Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );

        final appBar = AppBar(
          title: appBarTitle,
          actions: actions,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: colorScheme.outline),
          ),
        );

        final contentColumn = Column(
          children: [
            if (banner != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AltisTokens.spaceMd,
                  AltisTokens.spaceSm,
                  AltisTokens.spaceMd,
                  0,
                ),
                child: banner!,
              ),
            Expanded(child: body),
          ],
        );

        if (layout == AltisShellLayout.compact) {
          return Scaffold(
            appBar: appBar,
            body: contentColumn,
            floatingActionButton: floatingActionButton,
            bottomNavigationBar: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(
                      destination.selectedIcon ?? destination.icon,
                    ),
                    label: destination.label,
                    tooltip: destination.tooltip ?? destination.label,
                  ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: appBar,
          floatingActionButton: floatingActionButton,
          body: Row(
            children: [
              NavigationRail(
                extended: isExpanded,
                minWidth: AltisTokens.railMinWidth,
                minExtendedWidth: AltisTokens.railExtendedWidth,
                labelType: isExpanded
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                leading: railLeading,
                trailing: railTrailing,
                destinations: [
                  for (final destination in destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(
                        destination.selectedIcon ?? destination.icon,
                      ),
                      label: Text(
                        destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colorScheme.outline,
              ),
              Expanded(child: contentColumn),
            ],
          ),
        );
      },
    );
  }
}
