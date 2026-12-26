import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../shared/coach_formatting.dart';

/// Searchable Exercise Library showing read-only global seed badges alongside
/// club-owned create/edit/delete workflows gated by [ClubPermissionPolicy].
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  late final ExerciseLibraryController _exerciseController;
  late final AuthSessionController _authController;
  late final TextEditingController _searchController;
  StreamSubscription<ExerciseLibraryState>? _exerciseSub;
  StreamSubscription<AuthSessionState>? _authSub;

  ExerciseLibraryState _state = const ExerciseLibraryState();

  @override
  void initState() {
    super.initState();
    _exerciseController = coachDi<ExerciseLibraryController>();
    _authController = coachDi<AuthSessionController>();
    _state = _exerciseController.currentState;
    _searchController = TextEditingController(text: _state.searchQuery);

    _exerciseSub = _exerciseController.states.listen((next) {
      if (mounted) {
        setState(() => _state = next);
      }
    });
    _authSub = _authController.states.listen((authState) {
      if (authState is AuthAuthenticated && mounted) {
        unawaited(_exerciseController.loadExercises());
      }
    });

    if (_authController.currentState is AuthAuthenticated &&
        _state.exercises.isEmpty &&
        !_state.isLoading) {
      unawaited(_exerciseController.loadExercises());
    }
  }

  @override
  void dispose() {
    unawaited(_exerciseSub?.cancel());
    unawaited(_authSub?.cancel());
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final ctx = currentClubSession();
    final canCreate =
        ctx != null && ClubPermissionPolicy.canManageClubExercises(ctx);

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
                l10n.exerciseLibraryTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: l10n.actionRefresh,
                onPressed: ctx == null
                    ? null
                    : () => unawaited(_exerciseController.loadExercises()),
                icon: const Icon(Icons.refresh),
              ),
              if (canCreate)
                AltisActionButton(
                  label: l10n.exerciseCreateAction,
                  icon: Icons.add,
                  compact: true,
                  onPressed: () => unawaited(_showExerciseDialog()),
                ),
            ],
          ),
          const SizedBox(height: AltisTokens.spaceSm),
          Wrap(
            spacing: AltisTokens.spaceSm,
            runSpacing: AltisTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l10n.exerciseSearchHint,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    if (ctx != null) {
                      unawaited(
                        _exerciseController.loadExercises(searchQuery: value),
                      );
                    }
                  },
                ),
              ),
              FilterChip(
                label: Text(l10n.exerciseRecoveryMovementLabel),
                selected: _state.recoveryOnly,
                onSelected: ctx == null
                    ? null
                    : (selected) => unawaited(
                        _exerciseController.loadExercises(
                          recoveryOnly: selected,
                        ),
                      ),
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
            child: _state.exercises.isEmpty
                ? Center(child: Text(l10n.exerciseEmptySearch))
                : ListView.separated(
                    itemCount: _state.exercises.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AltisTokens.spaceSm),
                    itemBuilder: (context, index) {
                      final exercise = _state.exercises[index];
                      final canEdit =
                          ctx != null &&
                          ClubPermissionPolicy.canEditExercise(ctx, exercise);
                      return _buildExerciseCard(exercise, canEdit);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(ExerciseItem exercise, bool canEdit) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AltisTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exercise.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (exercise.isGlobalSeed)
                  Tooltip(
                    message: l10n.exerciseGlobalReadOnlyHint,
                    child: Chip(
                      avatar: const Icon(Icons.lock_outline, size: 16),
                      label: Text(l10n.exerciseGlobalSeedBadge),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  Chip(
                    avatar: const Icon(Icons.edit_note, size: 16),
                    label: Text(l10n.exerciseClubOwnedBadge),
                    visualDensity: VisualDensity.compact,
                  ),
                if (canEdit) ...[
                  IconButton(
                    tooltip: l10n.actionEdit,
                    onPressed: () =>
                        unawaited(_showExerciseDialog(existing: exercise)),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.actionDelete,
                    onPressed: () =>
                        unawaited(_exerciseController.deleteExercise(exercise)),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AltisTokens.spaceXs),
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              children: [
                Chip(
                  label: Text(exercise.movementPattern),
                  visualDensity: VisualDensity.compact,
                ),
                for (final eq in exercise.equipment)
                  Chip(label: Text(eq), visualDensity: VisualDensity.compact),
                if (exercise.isRecoveryMovement)
                  Chip(
                    avatar: const Icon(Icons.self_improvement, size: 16),
                    label: Text(l10n.categoryMobilityShort),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (exercise.cues.bullets.isNotEmpty) ...[
              const SizedBox(height: AltisTokens.spaceSm),
              for (final bullet in exercise.cues.bullets)
                Text(
                  '• $bullet',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showExerciseDialog({ExerciseItem? existing}) async {
    final payload =
        await showDialog<
          ({
            String name,
            String movementPattern,
            List<String> equipment,
            List<String> cueBullets,
            bool isRecovery,
          })
        >(
          context: context,
          builder: (_) => _ExerciseEditorDialog(existing: existing),
        );

    if (payload == null) return;
    if (existing == null) {
      await _exerciseController.createExercise(
        name: payload.name,
        movementPattern: payload.movementPattern,
        equipment: payload.equipment,
        cueBullets: payload.cueBullets,
        isRecoveryMovement: payload.isRecovery,
      );
    } else {
      await _exerciseController.updateExercise(
        existing: existing,
        name: payload.name,
        movementPattern: payload.movementPattern,
        equipment: payload.equipment,
        cueBullets: payload.cueBullets,
        isRecoveryMovement: payload.isRecovery,
      );
    }
  }
}

class _ExerciseEditorDialog extends StatefulWidget {
  const _ExerciseEditorDialog({this.existing});

  final ExerciseItem? existing;

  @override
  State<_ExerciseEditorDialog> createState() => _ExerciseEditorDialogState();
}

class _ExerciseEditorDialogState extends State<_ExerciseEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _patternController;
  late final TextEditingController _equipmentController;
  late final TextEditingController _cuesController;
  late bool _isRecovery;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _patternController = TextEditingController(
      text: existing?.movementPattern ?? '',
    );
    _equipmentController = TextEditingController(
      text: existing?.equipment.join(', ') ?? '',
    );
    _cuesController = TextEditingController(
      text: existing?.cues.bullets.join('\n') ?? '',
    );
    _isRecovery = existing?.isRecoveryMovement ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _patternController.dispose();
    _equipmentController.dispose();
    _cuesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    final existing = widget.existing;
    return AlertDialog(
      title: Text(
        existing == null ? l10n.exerciseCreateAction : l10n.actionEdit,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.exerciseNameLabel),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _patternController,
              decoration: InputDecoration(
                labelText: l10n.exerciseMovementPatternLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _equipmentController,
              decoration: InputDecoration(
                labelText: l10n.exerciseEquipmentLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _cuesController,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.exerciseCuesLabel),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.exerciseRecoveryMovementLabel),
              value: _isRecovery,
              onChanged: (value) => setState(() => _isRecovery = value),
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
          label: existing == null ? l10n.actionCreate : l10n.actionSave,
          compact: true,
          onPressed: () {
            final equipment = _equipmentController.text
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false);
            final cueBullets = _cuesController.text
                .split('\n')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false);
            Navigator.of(context).pop((
              name: _nameController.text.trim(),
              movementPattern: _patternController.text.trim(),
              equipment: equipment,
              cueBullets: cueBullets,
              isRecovery: _isRecovery,
            ));
          },
        ),
      ],
    );
  }
}
