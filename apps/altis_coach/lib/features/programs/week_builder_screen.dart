import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../shared/coach_formatting.dart';
import 'block_item_editor_dialog.dart';
import 'publish_week_dialog.dart';
import 'tier_preview_panel.dart';

/// Unified 7-day polymorphic Weekly Block Builder supporting all 10 [BlockType]
/// quick presets, all 7 [PrescriptionType]s, inline `scaling_variants`, live
/// [ScalingResolver] preview, Group Coach scope gating, and automatic
/// [NonMedicalBoundaryBanner] display on Mobility/Recovery tracks.
class WeekBuilderScreen extends StatefulWidget {
  const WeekBuilderScreen({
    super.key,
    required this.programId,
    required this.weekId,
  });

  final String programId;
  final String weekId;

  @override
  State<WeekBuilderScreen> createState() => _WeekBuilderScreenState();
}

class _WeekBuilderScreenState extends State<WeekBuilderScreen> {
  late final ProgramBuilderController _programController;
  late final ExerciseLibraryController _exerciseController;
  late final ClubWorkspaceController _workspaceController;
  late final AuthSessionController _authController;

  StreamSubscription<ProgramBuilderState>? _programSub;
  StreamSubscription<ExerciseLibraryState>? _exerciseSub;
  StreamSubscription<ClubWorkspaceState>? _workspaceSub;
  StreamSubscription<AuthSessionState>? _authSub;

  ProgramBuilderState _programState = const ProgramBuilderState();
  List<ExerciseItem> _exercises = const <ExerciseItem>[];
  List<TrainingGroupSummary> _groups = const <TrainingGroupSummary>[];
  PublishWeekResult? _lastPublishResult;
  AltisFailure? _publishFailure;
  PublishWeekSubmission? _lastPublishRequest;
  int _selectedDay = 1;
  bool _initializedDaySelection = false;

  @override
  void initState() {
    super.initState();
    _programController = coachDi<ProgramBuilderController>();
    _exerciseController = coachDi<ExerciseLibraryController>();
    _workspaceController = coachDi<ClubWorkspaceController>();
    _authController = coachDi<AuthSessionController>();

    _programState = _programController.currentState;
    _exercises = _exerciseController.currentState.exercises;
    _groups = _workspaceController.currentState.groups;

    _programSub = _programController.states.listen((next) {
      if (!mounted) return;
      setState(() {
        _programState = next;
        _maybePickInitialDay(next.activeWeek);
      });
    });
    _exerciseSub = _exerciseController.states.listen((next) {
      if (mounted) {
        setState(() => _exercises = next.exercises);
      }
    });
    _workspaceSub = _workspaceController.states.listen((next) {
      if (mounted) {
        setState(() => _groups = next.groups);
      }
    });
    _authSub = _authController.states.listen((authState) {
      if (authState is AuthAuthenticated && mounted) {
        _loadTargetWeek();
      }
    });

    if (_authController.currentState is AuthAuthenticated) {
      _loadTargetWeek();
    }
  }

  @override
  void didUpdateWidget(covariant WeekBuilderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.programId != widget.programId ||
        oldWidget.weekId != widget.weekId) {
      _initializedDaySelection = false;
      _loadTargetWeek();
    }
  }

  @override
  void dispose() {
    unawaited(_programSub?.cancel());
    unawaited(_exerciseSub?.cancel());
    unawaited(_workspaceSub?.cancel());
    unawaited(_authSub?.cancel());
    super.dispose();
  }

  void _loadTargetWeek() {
    final active = _programController.currentState.activeWeek;
    if (active == null ||
        active.program.id != widget.programId ||
        active.week.id != widget.weekId) {
      unawaited(
        _programController.openProgram(widget.programId, weekId: widget.weekId),
      );
    } else {
      _maybePickInitialDay(active);
    }
    if (_exerciseController.currentState.exercises.isEmpty &&
        !_exerciseController.currentState.isLoading) {
      unawaited(_exerciseController.loadExercises());
    }
    if (_workspaceController.currentState.groups.isEmpty &&
        !_workspaceController.currentState.isLoading) {
      unawaited(_workspaceController.loadWorkspace());
    }
  }

  void _maybePickInitialDay(ProgramWeekAggregate? aggregate) {
    if (_initializedDaySelection || aggregate == null) return;
    _initializedDaySelection = true;
    if (aggregate.templates.isNotEmpty) {
      _selectedDay = aggregate.templates.first.dayOfWeek;
    }
  }

  Map<String, String> get _exerciseNamesById => <String, String>{
    for (final ex in _exercises) ex.id: ex.name,
  };

  WeightUnit get _defaultUnit =>
      _workspaceController.currentState.club?.defaultUnit ?? WeightUnit.kg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final aggregate = _programState.activeWeek;
    final ctx = currentClubSession();

    if (_programState.isLoading && aggregate == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (aggregate == null ||
        aggregate.program.id != widget.programId ||
        aggregate.week.id != widget.weekId) {
      return Padding(
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_programState.lastError != null)
              AltisInlineBanner(
                tone: AltisBannerTone.error,
                message: _programState.lastError!.message,
              )
            else
              Text(l10n.builderNoProgramSelected),
            const SizedBox(height: AltisTokens.spaceSm),
            AltisActionButton(
              label: l10n.coachNavPrograms,
              variant: AltisActionVariant.secondary,
              compact: true,
              onPressed: () => context.go('/programs'),
            ),
          ],
        ),
      );
    }

    final canEdit =
        ctx != null &&
        ProgramPermissionPolicy.canEditProgramContent(
          ctx,
          aggregate.program,
          assignedGroupIds: aggregate.assignedGroupIds,
        );
    final canPublish =
        ctx != null && ProgramPermissionPolicy.canManagePrograms(ctx);
    final dayTemplates =
        aggregate.templatesByDay[_selectedDay] ?? const <WorkoutTemplate>[];
    final activeTemplate = dayTemplates.isNotEmpty ? dayTemplates.first : null;
    final deloadPct = (aggregate.week.deloadFactor * 100).round();

    return Padding(
      padding: const EdgeInsets.all(AltisTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AltisTokens.spaceSm,
            runSpacing: AltisTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.coachNavPrograms,
                onPressed: () => context.go('/programs'),
                icon: const Icon(Icons.arrow_back),
              ),
              Text(
                aggregate.program.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              AltisCategoryBadge(
                category: aggregate.program.category,
                compact: true,
              ),
              Chip(
                label: Text(
                  l10n.programVersionLabel(aggregate.program.version),
                ),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                label: Text(l10n.weekPhaseLabel(aggregate.week.phaseLabel)),
                visualDensity: VisualDensity.compact,
              ),
              if (deloadPct != 100)
                Chip(
                  label: Text(l10n.weekDeloadLabel(deloadPct)),
                  visualDensity: VisualDensity.compact,
                ),
              if (canPublish)
                AltisActionButton(
                  label: l10n.publishWeekAction,
                  icon: Icons.publish_outlined,
                  compact: true,
                  onPressed: () => unawaited(_openPublishDialog(aggregate)),
                ),
            ],
          ),
          const SizedBox(height: AltisTokens.spaceXs),
          Wrap(
            spacing: AltisTokens.spaceXs,
            runSpacing: AltisTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final week in _programState.weeks)
                ChoiceChip(
                  label: Text(l10n.weekBuilderTitle(week.weekNumber)),
                  selected: week.id == aggregate.week.id,
                  onSelected: (_) => context.go(
                    '/programs/${aggregate.program.id}/weeks/${week.id}',
                  ),
                ),
              if (canEdit)
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: Text(l10n.builderAddWeekAction),
                  onPressed: () => unawaited(_addNextWeek(aggregate.program)),
                ),
            ],
          ),
          if (aggregate.requiresNonMedicalBoundary) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            const NonMedicalBoundaryBanner(),
          ],
          if (!canEdit) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.warning,
              message: l10n.coachReadOnlyProgramNotice,
            ),
          ],
          if (_lastPublishResult != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.success,
              title: l10n.publishSuccessTitle,
              message: l10n.publishSuccessMessage(
                l10n.publishSummaryTemplates(
                  _lastPublishResult!.publishedTemplateCount,
                ),
                l10n.publishSummaryGroups(
                  _lastPublishResult!.assignedGroupIds.length,
                ),
                _lastPublishResult!.version,
              ),
              onDismiss: () => setState(() => _lastPublishResult = null),
            ),
          ],
          if (_publishFailure != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            _buildPublishFailureBanner(_publishFailure!, l10n),
          ] else if (_programState.lastError != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.error,
              message: _programState.lastError!.message,
            ),
          ],
          const SizedBox(height: AltisTokens.spaceSm),
          _buildSevenDaySelector(aggregate, l10n),
          const SizedBox(height: AltisTokens.spaceSm),
          if (_programState.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final editor = _buildDayEditor(
                  aggregate: aggregate,
                  template: activeTemplate,
                  canEdit: canEdit,
                );
                final preview = activeTemplate == null
                    ? null
                    : TierPreviewPanel(
                        programController: _programController,
                        template: activeTemplate,
                        exerciseNamesById: _exerciseNamesById,
                        unit: _defaultUnit,
                      );

                if (constraints.maxWidth >= AltisTokens.breakpointExpanded &&
                    preview != null) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: editor),
                      const SizedBox(width: AltisTokens.spaceMd),
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(child: preview),
                      ),
                    ],
                  );
                }

                return ListView(
                  children: [
                    editor,
                    if (preview != null) ...[
                      const SizedBox(height: AltisTokens.spaceMd),
                      preview,
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSevenDaySelector(
    ProgramWeekAggregate aggregate,
    AltisLocalizations l10n,
  ) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var day = 1; day <= 7; day++) ...[
          () {
            final templates =
                aggregate.templatesByDay[day] ?? const <WorkoutTemplate>[];
            final blockCount = templates.fold<int>(
              0,
              (sum, t) => sum + t.blocks.length,
            );
            return Padding(
              padding: const EdgeInsets.only(right: AltisTokens.spaceXs),
              child: ChoiceChip(
                label: Text(
                  '${dayShortLabel(l10n, day)} ($blockCount)',
                  style: AltisTokens.metricValueCompact.copyWith(fontSize: 13),
                ),
                selected: _selectedDay == day,
                onSelected: (_) => setState(() => _selectedDay = day),
              ),
            );
          }(),
        ],
      ],
    ),
  );

  Widget _buildDayEditor({
    required ProgramWeekAggregate aggregate,
    required WorkoutTemplate? template,
    required bool canEdit,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);

    if (template == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AltisTokens.spaceLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.builderEmptyDay, style: theme.textTheme.bodyMedium),
              if (canEdit) ...[
                const SizedBox(height: AltisTokens.spaceMd),
                AltisActionButton(
                  label: l10n.builderAddWorkoutDayAction,
                  icon: Icons.add,
                  compact: true,
                  onPressed: () => unawaited(_showCreateDayTemplateDialog()),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AltisTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          template.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          l10n.builderBlockCount(template.blocks.length),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (canEdit)
                        IconButton(
                          tooltip: l10n.actionDelete,
                          onPressed: () => unawaited(
                            _programController.deleteDayTemplate(template.id),
                          ),
                          icon: const Icon(Icons.delete_outline),
                        ),
                    ],
                  ),
                  if (template.coachBrief.isNotEmpty) ...[
                    const SizedBox(height: AltisTokens.spaceXs),
                    Text(
                      template.coachBrief,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (canEdit) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            Text(
              l10n.builderQuickPresetsHeading,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceXs),
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              children: [
                for (final blockType in BlockType.values)
                  AltisBlockTypeChip(
                    blockType: blockType,
                    onTap: () =>
                        unawaited(_addPresetBlock(template, blockType)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AltisTokens.spaceMd),
          if (template.blocks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AltisTokens.spaceMd),
                child: Text(l10n.builderEmptyDay),
              ),
            )
          else
            for (var idx = 0; idx < template.blocks.length; idx++)
              _buildBlockCard(
                template: template,
                block: template.blocks[idx],
                index: idx,
                canEdit: canEdit,
              ),
        ],
      ),
    );
  }

  Widget _buildBlockCard({
    required WorkoutTemplate template,
    required WorkoutBlock block,
    required int index,
    required bool canEdit,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final timerText = formatTimerSummary(l10n, block.timerConfig);

    return Card(
      margin: const EdgeInsets.only(bottom: AltisTokens.spaceSm),
      child: Padding(
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AltisBlockTypeChip(blockType: block.blockType),
                Text(
                  block.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (timerText.isNotEmpty)
                  Chip(
                    label: Text(timerText),
                    visualDensity: VisualDensity.compact,
                  ),
                if (canEdit) ...[
                  if (index > 0)
                    IconButton(
                      tooltip: WidgetsLocalizations.of(context).reorderItemUp,
                      onPressed: () =>
                          unawaited(_moveBlock(template, index, index - 1)),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                  if (index < template.blocks.length - 1)
                    IconButton(
                      tooltip: WidgetsLocalizations.of(context).reorderItemDown,
                      onPressed: () =>
                          unawaited(_moveBlock(template, index, index + 1)),
                      icon: const Icon(Icons.arrow_downward),
                    ),
                  IconButton(
                    tooltip: l10n.actionDelete,
                    onPressed: () =>
                        unawaited(_programController.deleteBlock(block.id)),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            for (final item in block.items)
              _buildBlockItemRow(block: block, item: item, canEdit: canEdit),
            if (canEdit) ...[
              const SizedBox(height: AltisTokens.spaceXs),
              AltisActionButton(
                label: l10n.builderAddItemAction,
                icon: Icons.add,
                variant: AltisActionVariant.secondary,
                compact: true,
                onPressed: () => unawaited(_openItemEditor(block: block)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBlockItemRow({
    required WorkoutBlock block,
    required BlockItem item,
    required bool canEdit,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final name = _exerciseNamesById[item.exerciseId] ?? item.exerciseId;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AltisTokens.spaceXs),
      padding: const EdgeInsets.all(AltisTokens.spaceSm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AltisTokens.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AltisTokens.spaceXs),
                Text(
                  formatPrescriptionSummary(item.prescription),
                  style: AltisTokens.metricValueCompact.copyWith(fontSize: 15),
                ),
                if (item.scalingVariants.isNotEmpty) ...[
                  const SizedBox(height: AltisTokens.spaceXs),
                  Wrap(
                    spacing: AltisTokens.spaceXs,
                    runSpacing: AltisTokens.spaceXs,
                    children: [
                      for (final tier in item.scalingVariants.keys)
                        AltisTierPill(tier: tier, selected: true),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (canEdit) ...[
            IconButton(
              tooltip: l10n.actionEdit,
              onPressed: () =>
                  unawaited(_openItemEditor(block: block, initialItem: item)),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: l10n.actionDelete,
              onPressed: () =>
                  unawaited(_programController.deleteBlockItem(item.id)),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _addNextWeek(ProgramTrackSummary program) async {
    final nextWeekNumber = _programState.weeks.isEmpty
        ? 1
        : _programState.weeks
                  .map((w) => w.weekNumber)
                  .reduce((a, b) => a > b ? a : b) +
              1;
    final res = await _programController.addWeek(weekNumber: nextWeekNumber);
    if (res case Ok<ProgramWeek>(value: final week) when mounted) {
      context.go('/programs/${program.id}/weeks/${week.id}');
    }
  }

  Future<void> _showCreateDayTemplateDialog() async {
    final payload =
        await showDialog<({String title, int minutes, String brief})>(
          context: context,
          builder: (_) => const _CreateDayTemplateDialog(),
        );
    if (payload != null && payload.title.isNotEmpty) {
      await _programController.createDayTemplate(
        dayOfWeek: _selectedDay,
        title: payload.title,
        estimatedMinutes: payload.minutes,
        coachBrief: payload.brief,
      );
    }
  }

  Future<void> _addPresetBlock(
    WorkoutTemplate template,
    BlockType blockType,
  ) async {
    final defaultExId = _exercises.isNotEmpty
        ? _exercises.first.id
        : 'ex-default';
    final secondaryExId = _exercises.length > 1
        ? _exercises[1].id
        : defaultExId;
    final pos = template.blocks.length;

    final block = switch (blockType) {
      BlockType.straightSets => ProgramBlockPreset.strengthStraightSets(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.superset => ProgramBlockPreset.superset(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        primaryExerciseId: defaultExId,
        secondaryExerciseId: secondaryExId,
      ),
      BlockType.circuit => ProgramBlockPreset.circuit(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseIds: <String>[defaultExId, secondaryExId],
      ),
      BlockType.emom => ProgramBlockPreset.conditioningEmom(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.amrap => ProgramBlockPreset.conditioningAmrap(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.forTime => ProgramBlockPreset.conditioningForTime(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.interval => ProgramBlockPreset.conditioningInterval(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.skillDrill => ProgramBlockPreset.sportSkillDrill(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.mobilityFlow => ProgramBlockPreset.mobilityFlow(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
      BlockType.benchmarkTest => ProgramBlockPreset.benchmarkTest(
        clubId: template.clubId,
        workoutTemplateId: template.id,
        position: pos,
        exerciseId: defaultExId,
      ),
    };

    await _programController.saveBlock(block);
  }

  Future<void> _moveBlock(
    WorkoutTemplate template,
    int fromIndex,
    int toIndex,
  ) async {
    final ids = template.blocks.map((b) => b.id).toList();
    final moved = ids.removeAt(fromIndex);
    ids.insert(toIndex, moved);
    await _programController.reorderBlocks(
      workoutTemplateId: template.id,
      orderedBlockIds: ids,
    );
  }

  Future<void> _openItemEditor({
    required WorkoutBlock block,
    BlockItem? initialItem,
  }) async {
    final edited = await showDialog<BlockItem>(
      context: context,
      builder: (_) => BlockItemEditorDialog(
        clubId: block.clubId,
        workoutBlockId: block.id,
        position: initialItem?.position ?? block.items.length,
        exercises: _exercises,
        defaultUnit: _defaultUnit,
        initialItem: initialItem,
      ),
    );
    if (edited != null) {
      await _programController.saveBlockItem(edited);
    }
  }

  Widget _buildPublishFailureBanner(
    AltisFailure failure,
    AltisLocalizations l10n,
  ) => switch (failure) {
    ConflictFailure() => AltisInlineBanner(
      tone: AltisBannerTone.error,
      title: l10n.publishConflictTitle,
      message: l10n.publishConflictMessage,
      actionLabel: l10n.publishRefreshAndRetryAction,
      onAction: () => unawaited(_refreshAndRetryPublish()),
      onDismiss: () => setState(() => _publishFailure = null),
    ),
    AuthorizationFailure() => AltisInlineBanner(
      tone: AltisBannerTone.error,
      title: l10n.publishPermissionDeniedTitle,
      message: l10n.publishPermissionDeniedMessage,
      onDismiss: () => setState(() => _publishFailure = null),
    ),
    ValidationFailure(:final message) => AltisInlineBanner(
      tone: AltisBannerTone.warning,
      title: l10n.publishValidationErrorTitle,
      message: message.isNotEmpty
          ? message
          : l10n.publishValidationErrorMessage,
      onDismiss: () => setState(() => _publishFailure = null),
    ),
    _ => AltisInlineBanner(
      tone: AltisBannerTone.error,
      message: failure.message,
      actionLabel: _lastPublishRequest == null ? null : l10n.actionRetry,
      onAction: _lastPublishRequest == null
          ? null
          : () => unawaited(_executePublish(_lastPublishRequest!)),
      onDismiss: () => setState(() => _publishFailure = null),
    ),
  };

  Future<void> _openPublishDialog(ProgramWeekAggregate aggregate) async {
    final submission = await showDialog<PublishWeekSubmission>(
      context: context,
      builder: (_) => PublishWeekDialog(
        aggregate: aggregate,
        availableGroups: _groups,
        initialGroupIds: _lastPublishRequest?.groupIds.toSet(),
        initialStartsOn: _lastPublishRequest?.startsOn,
        initialEndsOn: _lastPublishRequest?.endsOn,
        initialAcknowledgeNonMedical:
            _lastPublishRequest?.acknowledgeNonMedical ?? false,
      ),
    );
    if (submission != null) {
      await _executePublish(submission);
    }
  }

  Future<void> _executePublish(PublishWeekSubmission submission) async {
    setState(() {
      _lastPublishRequest = submission;
      _publishFailure = null;
      _lastPublishResult = null;
    });
    final res = await _programController.publishActiveWeek(
      groupIds: submission.groupIds,
      startsOn: submission.startsOn,
      endsOn: submission.endsOn,
      acknowledgeNonMedical: submission.acknowledgeNonMedical,
    );
    if (!mounted) return;
    switch (res) {
      case Ok<PublishWeekResult>(:final value):
        setState(() {
          _lastPublishResult = value;
          _publishFailure = null;
        });
      case Err<PublishWeekResult>(:final failure):
        setState(() {
          _publishFailure = failure;
          _lastPublishResult = null;
        });
    }
  }

  Future<void> _refreshAndRetryPublish() async {
    final pendingRequest = _lastPublishRequest;
    setState(() => _publishFailure = null);
    final refreshed = await _programController.openProgram(
      widget.programId,
      weekId: widget.weekId,
    );
    if (!mounted) return;
    if (refreshed case Err<ProgramBuilderState>(:final failure)) {
      setState(() => _publishFailure = failure);
      return;
    }
    if (pendingRequest != null) {
      await _executePublish(pendingRequest);
    }
  }
}

class _CreateDayTemplateDialog extends StatefulWidget {
  const _CreateDayTemplateDialog();

  @override
  State<_CreateDayTemplateDialog> createState() =>
      _CreateDayTemplateDialogState();
}

class _CreateDayTemplateDialogState extends State<_CreateDayTemplateDialog> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _minutesCtrl = TextEditingController(text: '60');
  final TextEditingController _briefCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _minutesCtrl.dispose();
    _briefCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    return AlertDialog(
      title: Text(l10n.builderAddWorkoutDayAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: l10n.builderWorkoutTitleLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _minutesCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.builderEstimatedMinutesLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _briefCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.builderCoachBriefLabel,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        AltisActionButton(
          label: l10n.actionCreate,
          compact: true,
          onPressed: () => Navigator.of(context).pop((
            title: _titleCtrl.text.trim(),
            minutes: int.tryParse(_minutesCtrl.text.trim()) ?? 60,
            brief: _briefCtrl.text.trim(),
          )),
        ),
      ],
    );
  }
}
