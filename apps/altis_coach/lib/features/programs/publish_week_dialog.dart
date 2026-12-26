import 'package:altis_club/altis_club.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/coach_formatting.dart';

/// Structured payload returned when [PublishWeekDialog] is confirmed.
typedef PublishWeekSubmission = ({
  List<String> groupIds,
  String startsOn,
  String? endsOn,
  bool acknowledgeNonMedical,
});

/// Dedicated modal dialog for publishing a [ProgramWeekAggregate] to one or
/// more active [TrainingGroupSummary] cohorts with date-range validation and
/// mandatory non-medical boundary confirmation.
class PublishWeekDialog extends StatefulWidget {
  const PublishWeekDialog({
    super.key,
    required this.aggregate,
    required this.availableGroups,
    this.initialGroupIds,
    this.initialStartsOn,
    this.initialEndsOn,
    this.initialAcknowledgeNonMedical = false,
  });

  final ProgramWeekAggregate aggregate;
  final List<TrainingGroupSummary> availableGroups;
  final Set<String>? initialGroupIds;
  final String? initialStartsOn;
  final String? initialEndsOn;
  final bool initialAcknowledgeNonMedical;

  @override
  State<PublishWeekDialog> createState() => _PublishWeekDialogState();
}

class _PublishWeekDialogState extends State<PublishWeekDialog> {
  late final Set<String> _selectedGroupIds;
  late final TextEditingController _startsOnCtrl;
  late final TextEditingController _endsOnCtrl;
  late bool _acknowledgeNonMedical;
  String? _validationError;

  List<TrainingGroupSummary> get _activeGroups => widget.availableGroups
      .where((g) => !g.isArchived)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    final activeIds = _activeGroups.map((g) => g.id).toSet();
    final seedIds = widget.initialGroupIds ?? widget.aggregate.assignedGroupIds;
    _selectedGroupIds = seedIds.where(activeIds.contains).toSet();

    final todayUtc = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    _startsOnCtrl = TextEditingController(
      text: widget.initialStartsOn ?? todayUtc,
    );
    _endsOnCtrl = TextEditingController(text: widget.initialEndsOn ?? '');
    _acknowledgeNonMedical =
        widget.initialAcknowledgeNonMedical ||
        widget.aggregate.program.requiresNonMedicalAck;
  }

  @override
  void dispose() {
    _startsOnCtrl.dispose();
    _endsOnCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final groups = _activeGroups;
    final requiresAck = widget.aggregate.requiresNonMedicalBoundary;

    return AlertDialog(
      title: Text(l10n.publishDialogTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AltisTokens.spaceXs,
                runSpacing: AltisTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.aggregate.program.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AltisCategoryBadge(
                    category: widget.aggregate.program.category,
                    compact: true,
                  ),
                  Chip(
                    label: Text(
                      l10n.programVersionLabel(
                        widget.aggregate.program.version,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(
                      l10n.weekBuilderTitle(widget.aggregate.week.weekNumber),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: AltisTokens.spaceXs),
              Text(
                l10n.publishSummaryTemplates(widget.aggregate.templates.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: AltisTokens.spaceSm),
                AltisInlineBanner(
                  tone: AltisBannerTone.warning,
                  message: _validationError!,
                ),
              ],
              const SizedBox(height: AltisTokens.spaceMd),
              Text(
                l10n.publishSelectGroupsLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AltisTokens.spaceXs),
              if (groups.isEmpty)
                Text(
                  l10n.rosterEmptyGroups,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final group in groups)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(group.name),
                    subtitle: Text(group.disciplineTag),
                    value: _selectedGroupIds.contains(group.id),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedGroupIds.add(group.id);
                        } else {
                          _selectedGroupIds.remove(group.id);
                        }
                        _validationError = null;
                      });
                    },
                  ),
              const SizedBox(height: AltisTokens.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _startsOnCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.publishStartsOnLabel,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: AltisTokens.spaceSm),
                  Expanded(
                    child: TextField(
                      controller: _endsOnCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.publishEndsOnLabel,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              if (requiresAck) ...[
                const SizedBox(height: AltisTokens.spaceMd),
                const NonMedicalBoundaryBanner(),
                const SizedBox(height: AltisTokens.spaceXs),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    l10n.publishConfirmNonMedicalLabel,
                    style: theme.textTheme.bodySmall,
                  ),
                  value: _acknowledgeNonMedical,
                  onChanged: (checked) {
                    setState(() {
                      _acknowledgeNonMedical = checked == true;
                      _validationError = null;
                    });
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        AltisActionButton(
          label: l10n.publishWeekAction,
          icon: Icons.publish_outlined,
          compact: true,
          onPressed: _submit,
        ),
      ],
    );
  }

  void _submit() {
    final l10n = coachL10n(context);
    if (_selectedGroupIds.isEmpty) {
      setState(() => _validationError = l10n.publishValidationErrorMessage);
      return;
    }

    final startsOn = _startsOnCtrl.text.trim();
    final rawEnds = _endsOnCtrl.text.trim();
    final endsOn = rawEnds.isEmpty ? null : rawEnds;
    try {
      ProgramAssignment.validateDateRange(startsOn: startsOn, endsOn: endsOn);
    } on FormatException catch (e) {
      setState(() => _validationError = e.message);
      return;
    }

    if (widget.aggregate.requiresNonMedicalBoundary &&
        !_acknowledgeNonMedical) {
      setState(() => _validationError = l10n.publishConfirmNonMedicalLabel);
      return;
    }

    Navigator.of(context).pop((
      groupIds: _selectedGroupIds.toList(growable: false),
      startsOn: startsOn,
      endsOn: endsOn,
      acknowledgeNonMedical: _acknowledgeNonMedical,
    ));
  }
}
