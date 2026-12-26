import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_programs/altis_programs.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../shared/coach_formatting.dart';

/// Multi-category program index allowing coaches to browse, filter, create, and
/// launch the unified 7-day polymorphic Weekly Block Builder.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  late final ProgramBuilderController _programController;
  late final AuthSessionController _authController;
  StreamSubscription<ProgramBuilderState>? _programSub;
  StreamSubscription<AuthSessionState>? _authSub;

  ProgramBuilderState _state = const ProgramBuilderState();
  ProgramCategory? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _programController = coachDi<ProgramBuilderController>();
    _authController = coachDi<AuthSessionController>();
    _state = _programController.currentState;

    _programSub = _programController.states.listen((next) {
      if (mounted) {
        setState(() => _state = next);
      }
    });
    _authSub = _authController.states.listen((authState) {
      if (authState is AuthAuthenticated && mounted) {
        unawaited(_programController.loadPrograms(category: _categoryFilter));
      }
    });

    if (_authController.currentState is AuthAuthenticated &&
        _state.programs.isEmpty &&
        !_state.isLoading) {
      unawaited(_programController.loadPrograms(category: _categoryFilter));
    }
  }

  @override
  void dispose() {
    unawaited(_programSub?.cancel());
    unawaited(_authSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final ctx = currentClubSession();
    final canManage =
        ctx != null && ProgramPermissionPolicy.canManagePrograms(ctx);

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
              Text(
                l10n.programsTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: l10n.actionRefresh,
                onPressed: ctx == null
                    ? null
                    : () => unawaited(
                        _programController.loadPrograms(
                          category: _categoryFilter,
                        ),
                      ),
                icon: const Icon(Icons.refresh),
              ),
              if (canManage)
                AltisActionButton(
                  label: l10n.programCreateAction,
                  icon: Icons.add,
                  compact: true,
                  onPressed: () => unawaited(_showCreateProgramDialog()),
                ),
            ],
          ),
          const SizedBox(height: AltisTokens.spaceSm),
          Wrap(
            spacing: AltisTokens.spaceXs,
            runSpacing: AltisTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: Text(l10n.filterAll),
                selected: _categoryFilter == null,
                onSelected: ctx == null
                    ? null
                    : (_) {
                        setState(() => _categoryFilter = null);
                        unawaited(_programController.loadPrograms());
                      },
              ),
              for (final category in ProgramCategory.values)
                AltisCategoryBadge(
                  category: category,
                  compact: true,
                  selected: _categoryFilter == category,
                  onTap: ctx == null
                      ? null
                      : () {
                          final next = _categoryFilter == category
                              ? null
                              : category;
                          setState(() => _categoryFilter = next);
                          unawaited(
                            _programController.loadPrograms(category: next),
                          );
                        },
                ),
            ],
          ),
          if (_state.lastError != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.error,
              message: _state.lastError!.message,
            ),
          ],
          const SizedBox(height: AltisTokens.spaceMd),
          if (_state.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: _state.programs.isEmpty
                ? Center(child: Text(l10n.programsEmpty))
                : ListView.separated(
                    itemCount: _state.programs.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AltisTokens.spaceSm),
                    itemBuilder: (context, index) {
                      final program = _state.programs[index];
                      return _buildProgramCard(program);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgramCard(ProgramTrackSummary program) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
        onTap: () => unawaited(_openProgram(program)),
        child: Padding(
          padding: const EdgeInsets.all(AltisTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      program.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(programStatusLabel(l10n, program.status)),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: AltisTokens.spaceXs),
                  Text(
                    l10n.programVersionLabel(program.version),
                    style: AltisTokens.metricValueCompact.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AltisTokens.spaceSm),
              Wrap(
                spacing: AltisTokens.spaceSm,
                runSpacing: AltisTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AltisCategoryBadge(category: program.category),
                  if (program.requiresNonMedicalAck)
                    const Icon(Icons.info_outline, size: 18),
                ],
              ),
              if (program.description.isNotEmpty) ...[
                const SizedBox(height: AltisTokens.spaceSm),
                Text(program.description, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProgram(ProgramTrackSummary program) async {
    final opened = await _programController.openProgram(program.id);
    if (opened case Err<ProgramBuilderState>()) return;

    final nextState = _programController.currentState;
    String? targetWeekId;
    if (nextState.weeks.isNotEmpty) {
      targetWeekId = nextState.weeks.first.id;
    } else {
      final ctx = currentClubSession();
      final canEdit =
          ctx != null &&
          ProgramPermissionPolicy.canEditProgramContent(ctx, program);
      if (canEdit) {
        final createdWeek = await _programController.addWeek(weekNumber: 1);
        if (createdWeek case Ok<ProgramWeek>(:final value)) {
          targetWeekId = value.id;
        }
      }
    }

    if (targetWeekId != null && mounted) {
      context.go('/programs/${program.id}/weeks/$targetWeekId');
    }
  }

  Future<void> _showCreateProgramDialog() async {
    final payload =
        await showDialog<
          ({String title, ProgramCategory category, String description})
        >(context: context, builder: (_) => const _CreateProgramDialog());

    if (payload != null && payload.title.isNotEmpty) {
      final createdRes = await _programController.createProgram(
        title: payload.title,
        category: payload.category,
        description: payload.description,
        requiresNonMedicalAck: payload.category.requiresNonMedicalBoundary,
      );
      if (createdRes case Ok<ProgramTrackSummary>(:final value)) {
        final weekRes = await _programController.addWeek(weekNumber: 1);
        if (weekRes case Ok<ProgramWeek>(value: final week) when mounted) {
          context.go('/programs/${value.id}/weeks/${week.id}');
        }
      }
    }
  }
}

class _CreateProgramDialog extends StatefulWidget {
  const _CreateProgramDialog();

  @override
  State<_CreateProgramDialog> createState() => _CreateProgramDialogState();
}

class _CreateProgramDialogState extends State<_CreateProgramDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  ProgramCategory _selectedCategory = ProgramCategory.periodizedHybrid;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    return AlertDialog(
      title: Text(l10n.programCreateAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(labelText: l10n.programTitleLabel),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.programDescriptionLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceMd),
            Text(l10n.programCategoryLabel),
            const SizedBox(height: AltisTokens.spaceXs),
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              children: [
                for (final category in ProgramCategory.values)
                  AltisCategoryBadge(
                    category: category,
                    compact: true,
                    selected: _selectedCategory == category,
                    onTap: () => setState(() => _selectedCategory = category),
                  ),
              ],
            ),
            if (_selectedCategory.requiresNonMedicalBoundary) ...[
              const SizedBox(height: AltisTokens.spaceMd),
              const NonMedicalBoundaryBanner(),
            ],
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
            title: _titleController.text.trim(),
            category: _selectedCategory,
            description: _descController.text.trim(),
          )),
        ),
      ],
    );
  }
}
