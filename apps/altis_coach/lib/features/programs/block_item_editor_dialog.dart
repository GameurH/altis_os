import 'package:altis_club/altis_club.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/coach_formatting.dart';

/// Modal dialog for creating or editing a [BlockItem], including typed fields
/// for all 7 [PrescriptionType]s and inline [ScalingTier] `scaling_variants`
/// validated eagerly with [ScalingResolver.resolvePrescription].
class BlockItemEditorDialog extends StatefulWidget {
  const BlockItemEditorDialog({
    super.key,
    required this.clubId,
    required this.workoutBlockId,
    required this.position,
    required this.exercises,
    required this.defaultUnit,
    this.initialItem,
  });

  final String clubId;
  final String workoutBlockId;
  final int position;
  final List<ExerciseItem> exercises;
  final WeightUnit defaultUnit;
  final BlockItem? initialItem;

  @override
  State<BlockItemEditorDialog> createState() => _BlockItemEditorDialogState();
}

final class _TierDraft {
  _TierDraft({
    this.enabled = false,
    this.exerciseId,
    this.prescriptionType,
    String restSecondsText = '',
    String tempoText = '',
    String setsText = '',
    String repsMinText = '',
    String repsMaxText = '',
    String valueText = '',
    String secondaryText = '',
  }) : restSecondsCtrl = TextEditingController(text: restSecondsText),
       tempoCtrl = TextEditingController(text: tempoText),
       setsCtrl = TextEditingController(text: setsText),
       repsMinCtrl = TextEditingController(text: repsMinText),
       repsMaxCtrl = TextEditingController(text: repsMaxText),
       valueCtrl = TextEditingController(text: valueText),
       secondaryCtrl = TextEditingController(text: secondaryText);

  bool enabled;
  String? exerciseId;
  PrescriptionType? prescriptionType;
  final TextEditingController restSecondsCtrl;
  final TextEditingController tempoCtrl;
  final TextEditingController setsCtrl;
  final TextEditingController repsMinCtrl;
  final TextEditingController repsMaxCtrl;
  final TextEditingController valueCtrl;
  final TextEditingController secondaryCtrl;

  void dispose() {
    restSecondsCtrl.dispose();
    tempoCtrl.dispose();
    setsCtrl.dispose();
    repsMinCtrl.dispose();
    repsMaxCtrl.dispose();
    valueCtrl.dispose();
    secondaryCtrl.dispose();
  }
}

class _BlockItemEditorDialogState extends State<BlockItemEditorDialog> {
  late String _exerciseId;
  late PrescriptionType _type;
  late WeightUnit _unit;
  bool _unilateral = false;
  String? _validationError;

  late final TextEditingController _setsCtrl;
  late final TextEditingController _repsMinCtrl;
  late final TextEditingController _repsMaxCtrl;
  late final TextEditingController _loadCtrl;
  late final TextEditingController _pctCtrl;
  late final TextEditingController _rpeCtrl;
  late final TextEditingController _rirCtrl;
  late final TextEditingController _roundsCtrl;
  late final TextEditingController _workSecCtrl;
  late final TextEditingController _restWorkSecCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _wattsCtrl;
  late final TextEditingController _intervalsCtrl;
  late final TextEditingController _distanceCtrl;
  late final TextEditingController _paceCtrl;
  late final TextEditingController _holdSecCtrl;
  late final TextEditingController _cadenceCtrl;
  late final TextEditingController _attemptsCtrl;
  late final TextEditingController _focusCueCtrl;
  late final TextEditingController _restSecCtrl;
  late final TextEditingController _tempoCtrl;

  late final Map<ScalingTier, _TierDraft> _tierDrafts;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    _exerciseId =
        initial?.exerciseId ??
        (widget.exercises.isNotEmpty ? widget.exercises.first.id : '');
    _type = initial?.prescriptionType ?? PrescriptionType.pct1rm;
    _unit = widget.defaultUnit;

    final rx = initial?.prescription;
    _setsCtrl = TextEditingController(text: _initialSets(rx).toString());
    _repsMinCtrl = TextEditingController(text: _initialRepsMin(rx).toString());
    _repsMaxCtrl = TextEditingController(text: _initialRepsMax(rx).toString());
    _loadCtrl = TextEditingController(
      text: rx is LoadRepsPrescription && rx.targetLoad != null
          ? formatDecimal(rx.targetLoad!)
          : '',
    );
    if (rx is LoadRepsPrescription) _unit = rx.unit;
    _pctCtrl = TextEditingController(
      text: rx is Pct1RmPrescription
          ? (rx.pct1rm * 100).round().toString()
          : '80',
    );
    _rpeCtrl = TextEditingController(
      text: switch (rx) {
        Pct1RmPrescription(:final targetRpe) when targetRpe != null =>
          formatDecimal(targetRpe),
        RpeRirPrescription(:final targetRpe) => formatDecimal(targetRpe),
        _ => '8',
      },
    );
    _rirCtrl = TextEditingController(
      text: rx is RpeRirPrescription && rx.targetRir != null
          ? rx.targetRir.toString()
          : '2',
    );
    _roundsCtrl = TextEditingController(
      text: rx is TimeIntervalPrescription ? rx.rounds.toString() : '6',
    );
    _workSecCtrl = TextEditingController(
      text: rx is TimeIntervalPrescription ? rx.workSeconds.toString() : '45',
    );
    _restWorkSecCtrl = TextEditingController(
      text: rx is TimeIntervalPrescription ? rx.restSeconds.toString() : '15',
    );
    _caloriesCtrl = TextEditingController(
      text: rx is TimeIntervalPrescription && rx.targetCalories != null
          ? rx.targetCalories.toString()
          : '',
    );
    _wattsCtrl = TextEditingController(
      text: rx is TimeIntervalPrescription && rx.targetWatts != null
          ? rx.targetWatts.toString()
          : '',
    );
    _intervalsCtrl = TextEditingController(
      text: rx is DistancePacePrescription ? rx.intervals.toString() : '4',
    );
    _distanceCtrl = TextEditingController(
      text: rx is DistancePacePrescription
          ? formatDecimal(rx.distanceMeters)
          : '500',
    );
    _paceCtrl = TextEditingController(
      text: rx is DistancePacePrescription && rx.targetPaceSecPer500m != null
          ? formatDecimal(rx.targetPaceSecPer500m!)
          : '',
    );
    _holdSecCtrl = TextEditingController(
      text: rx is HoldBreathPrescription ? rx.holdSeconds.toString() : '60',
    );
    _unilateral = rx is HoldBreathPrescription ? rx.unilateral : false;
    _cadenceCtrl = TextEditingController(
      text: rx is HoldBreathPrescription ? (rx.breathCadence ?? '') : '',
    );
    _attemptsCtrl = TextEditingController(
      text: rx is DrillQualityPrescription ? rx.attemptsPerSet.toString() : '3',
    );
    _focusCueCtrl = TextEditingController(
      text: rx is DrillQualityPrescription ? rx.focusCue : '',
    );
    _restSecCtrl = TextEditingController(
      text: initial?.restSeconds?.toString() ?? '',
    );
    _tempoCtrl = TextEditingController(text: initial?.tempo ?? '');

    _tierDrafts = <ScalingTier, _TierDraft>{
      for (final tier in ScalingTier.values)
        tier: _draftFromOverride(initial?.scalingVariants[tier]),
    };
  }

  _TierDraft _draftFromOverride(TierScalingOverride? ov) {
    if (ov == null) return _TierDraft();
    final patch = ov.prescriptionPatch;
    return _TierDraft(
      enabled: true,
      exerciseId: ov.exerciseId,
      prescriptionType: ov.prescriptionType,
      restSecondsText: ov.restSeconds?.toString() ?? '',
      tempoText: ov.tempo ?? '',
      setsText: (patch['sets'] ?? patch['rounds'] ?? patch['intervals'] ?? '')
          .toString(),
      repsMinText:
          (patch['reps_min'] ??
                  patch['hold_sec'] ??
                  patch['work_sec'] ??
                  patch['distance_m'] ??
                  patch['attempts_per_set'] ??
                  '')
              .toString(),
      repsMaxText: (patch['reps_max'] ?? patch['rest_sec'] ?? '').toString(),
      valueText: patch['pct_1rm'] is num
          ? ((patch['pct_1rm']! as num) * 100).round().toString()
          : (patch['target_rpe'] ?? patch['target_calories'] ?? '').toString(),
      secondaryText:
          (patch['target_rir'] ??
                  patch['target_load'] ??
                  patch['breath_cadence'] ??
                  patch['focus_cue'] ??
                  '')
              .toString(),
    );
  }

  @override
  void dispose() {
    for (final ctrl in [
      _setsCtrl,
      _repsMinCtrl,
      _repsMaxCtrl,
      _loadCtrl,
      _pctCtrl,
      _rpeCtrl,
      _rirCtrl,
      _roundsCtrl,
      _workSecCtrl,
      _restWorkSecCtrl,
      _caloriesCtrl,
      _wattsCtrl,
      _intervalsCtrl,
      _distanceCtrl,
      _paceCtrl,
      _holdSecCtrl,
      _cadenceCtrl,
      _attemptsCtrl,
      _focusCueCtrl,
      _restSecCtrl,
      _tempoCtrl,
    ]) {
      ctrl.dispose();
    }
    for (final draft in _tierDrafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  bool get _triggersNonMedical =>
      _type == PrescriptionType.holdBreath ||
      _tierDrafts.values.any(
        (d) => d.enabled && d.prescriptionType == PrescriptionType.holdBreath,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    final exerciseOptions = <String, String>{
      for (final ex in widget.exercises) ex.id: ex.name,
      if (_exerciseId.isNotEmpty &&
          !widget.exercises.any((ex) => ex.id == _exerciseId))
        _exerciseId: _exerciseId,
    };

    return AlertDialog(
      title: Text(
        widget.initialItem == null
            ? l10n.builderAddItemAction
            : l10n.actionEdit,
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_validationError != null) ...[
                AltisInlineBanner(
                  tone: AltisBannerTone.error,
                  message: _validationError!,
                ),
                const SizedBox(height: AltisTokens.spaceSm),
              ],
              if (_triggersNonMedical) ...[
                const NonMedicalBoundaryBanner(),
                const SizedBox(height: AltisTokens.spaceSm),
              ],
              if (exerciseOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _exerciseId,
                  decoration: InputDecoration(
                    labelText: l10n.exerciseNameLabel,
                  ),
                  items: [
                    for (final entry in exerciseOptions.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _exerciseId = value);
                    }
                  },
                )
              else
                TextFormField(
                  initialValue: _exerciseId,
                  decoration: InputDecoration(
                    labelText: l10n.exerciseNameLabel,
                  ),
                  onChanged: (value) => _exerciseId = value.trim(),
                ),
              const SizedBox(height: AltisTokens.spaceSm),
              DropdownButtonFormField<PrescriptionType>(
                initialValue: _type,
                decoration: InputDecoration(
                  labelText: l10n.builderPrescriptionHeading,
                ),
                items: [
                  for (final t in PrescriptionType.values)
                    DropdownMenuItem(
                      value: t,
                      child: Text(prescriptionTypeLabel(l10n, t)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _type = value);
                  }
                },
              ),
              const SizedBox(height: AltisTokens.spaceSm),
              _buildBasePrescriptionFields(l10n),
              const SizedBox(height: AltisTokens.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _restSecCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '${l10n.timerLabelRest} (s)',
                      ),
                    ),
                  ),
                  const SizedBox(width: AltisTokens.spaceSm),
                  Expanded(
                    child: TextField(
                      controller: _tempoCtrl,
                      decoration: const InputDecoration(labelText: 'Tempo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AltisTokens.spaceMd),
              Text(
                l10n.builderScalingVariantsHeading,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AltisTokens.spaceXs),
              for (final tier in ScalingTier.values)
                _buildTierOverrideCard(tier, l10n, exerciseOptions),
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
          label: widget.initialItem == null
              ? l10n.actionCreate
              : l10n.actionSave,
          compact: true,
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _buildBasePrescriptionFields(
    AltisLocalizations l10n,
  ) => switch (_type) {
    PrescriptionType.loadReps => Column(
      children: [
        _setsRepsRow(),
        const SizedBox(height: AltisTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _loadCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Target Load'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: DropdownButtonFormField<WeightUnit>(
                initialValue: _unit,
                decoration: const InputDecoration(labelText: 'Unit'),
                items: [
                  for (final u in WeightUnit.values)
                    DropdownMenuItem(value: u, child: Text(u.wireValue)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _unit = value);
                },
              ),
            ),
          ],
        ),
      ],
    ),
    PrescriptionType.pct1rm => Column(
      children: [
        _setsRepsRow(),
        const SizedBox(height: AltisTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _pctCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '${l10n.prescriptionPct1Rm} (%)',
                ),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _rpeCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Target RPE'),
              ),
            ),
          ],
        ),
      ],
    ),
    PrescriptionType.rpeRir => Column(
      children: [
        _setsRepsRow(),
        const SizedBox(height: AltisTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _rpeCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Target RPE'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _rirCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Target RIR'),
              ),
            ),
          ],
        ),
      ],
    ),
    PrescriptionType.timeInterval => Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _roundsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rounds'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _workSecCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Work (s)'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _restWorkSecCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rest (s)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AltisTokens.spaceSm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _caloriesCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Calories'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _wattsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Watts'),
              ),
            ),
          ],
        ),
      ],
    ),
    PrescriptionType.distancePace => Row(
      children: [
        Expanded(
          child: TextField(
            controller: _intervalsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Intervals'),
          ),
        ),
        const SizedBox(width: AltisTokens.spaceSm),
        Expanded(
          child: TextField(
            controller: _distanceCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Distance (m)'),
          ),
        ),
        const SizedBox(width: AltisTokens.spaceSm),
        Expanded(
          child: TextField(
            controller: _paceCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Pace (s/500m)'),
          ),
        ),
      ],
    ),
    PrescriptionType.holdBreath => Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _setsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sets'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _holdSecCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Hold (s)'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _cadenceCtrl,
                decoration: const InputDecoration(labelText: 'Cadence'),
              ),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Unilateral'),
          value: _unilateral,
          onChanged: (value) => setState(() => _unilateral = value),
        ),
      ],
    ),
    PrescriptionType.drillQuality => Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _setsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sets'),
              ),
            ),
            const SizedBox(width: AltisTokens.spaceSm),
            Expanded(
              child: TextField(
                controller: _attemptsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Attempts'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AltisTokens.spaceSm),
        TextField(
          controller: _focusCueCtrl,
          decoration: const InputDecoration(labelText: 'Focus cue'),
        ),
      ],
    ),
  };

  Widget _setsRepsRow() => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _setsCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Sets'),
        ),
      ),
      const SizedBox(width: AltisTokens.spaceSm),
      Expanded(
        child: TextField(
          controller: _repsMinCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Reps min'),
        ),
      ),
      const SizedBox(width: AltisTokens.spaceSm),
      Expanded(
        child: TextField(
          controller: _repsMaxCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Reps max'),
        ),
      ),
    ],
  );

  Widget _buildTierOverrideCard(
    ScalingTier tier,
    AltisLocalizations l10n,
    Map<String, String> exerciseOptions,
  ) {
    final draft = _tierDrafts[tier]!;
    final effectiveType = draft.prescriptionType ?? _type;

    return Card(
      margin: const EdgeInsets.only(bottom: AltisTokens.spaceSm),
      child: Padding(
        padding: const EdgeInsets.all(AltisTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AltisTierPill(tier: tier, selected: draft.enabled),
                const Spacer(),
                Switch(
                  value: draft.enabled,
                  onChanged: (value) => setState(() => draft.enabled = value),
                ),
              ],
            ),
            if (draft.enabled) ...[
              const SizedBox(height: AltisTokens.spaceXs),
              DropdownButtonFormField<PrescriptionType?>(
                initialValue: draft.prescriptionType,
                decoration: InputDecoration(
                  labelText: l10n.builderPrescriptionHeading,
                  isDense: true,
                ),
                items: [
                  DropdownMenuItem<PrescriptionType?>(
                    value: null,
                    child: Text(prescriptionTypeLabel(l10n, _type)),
                  ),
                  for (final t in PrescriptionType.values)
                    if (t != _type)
                      DropdownMenuItem<PrescriptionType?>(
                        value: t,
                        child: Text(prescriptionTypeLabel(l10n, t)),
                      ),
                ],
                onChanged: (value) =>
                    setState(() => draft.prescriptionType = value),
              ),
              if (exerciseOptions.isNotEmpty) ...[
                const SizedBox(height: AltisTokens.spaceXs),
                DropdownButtonFormField<String?>(
                  initialValue: draft.exerciseId,
                  decoration: InputDecoration(
                    labelText: l10n.exerciseNameLabel,
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.filterAll),
                    ),
                    for (final entry in exerciseOptions.entries)
                      DropdownMenuItem<String?>(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => draft.exerciseId = value),
                ),
              ],
              const SizedBox(height: AltisTokens.spaceXs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: draft.setsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: switch (effectiveType) {
                          PrescriptionType.timeInterval => 'Rounds',
                          PrescriptionType.distancePace => 'Intervals',
                          _ => 'Sets',
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: AltisTokens.spaceXs),
                  Expanded(
                    child: TextField(
                      controller: draft.repsMinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: switch (effectiveType) {
                          PrescriptionType.timeInterval => 'Work (s)',
                          PrescriptionType.holdBreath => 'Hold (s)',
                          PrescriptionType.distancePace => 'Distance (m)',
                          PrescriptionType.drillQuality => 'Attempts',
                          _ => 'Reps min',
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: AltisTokens.spaceXs),
                  Expanded(
                    child: TextField(
                      controller: draft.repsMaxCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText:
                            effectiveType == PrescriptionType.timeInterval
                            ? 'Rest (s)'
                            : 'Reps max',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AltisTokens.spaceXs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: draft.valueCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: switch (effectiveType) {
                          PrescriptionType.pct1rm => '%1RM (%)',
                          PrescriptionType.rpeRir => 'Target RPE',
                          PrescriptionType.timeInterval => 'Calories',
                          _ => 'Override value',
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: AltisTokens.spaceXs),
                  Expanded(
                    child: TextField(
                      controller: draft.restSecondsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: '${l10n.timerLabelRest} (s)',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _submit() {
    try {
      if (_exerciseId.trim().isEmpty) {
        throw const FormatException('Exercise is required.');
      }
      final base = _buildBasePrescription();
      final restSeconds = _optInt(_restSecCtrl.text);
      final tempo = _optNonEmpty(_tempoCtrl.text);

      final variants = <ScalingTier, TierScalingOverride>{};
      for (final entry in _tierDrafts.entries) {
        final draft = entry.value;
        if (!draft.enabled) continue;
        final override = _buildTierOverride(draft);
        // Validate eagerly against ScalingResolver so corrupt overrides never leave the dialog.
        ScalingResolver.resolvePrescription(base: base, override: override);
        variants[entry.key] = override;
      }

      final item = BlockItem(
        id: widget.initialItem?.id ?? UuidV7.generate(),
        clubId: widget.clubId,
        workoutBlockId: widget.workoutBlockId,
        exerciseId: _exerciseId.trim(),
        position: widget.initialItem?.position ?? widget.position,
        prescription: base,
        scalingVariants: variants,
        restSeconds: restSeconds,
        tempo: tempo,
      );
      Navigator.of(context).pop(item);
    } on FormatException catch (e) {
      setState(() => _validationError = e.message);
    }
  }

  Prescription _buildBasePrescription() => switch (_type) {
    PrescriptionType.loadReps => LoadRepsPrescription(
      sets: _reqInt(_setsCtrl.text, 'Sets', min: 1),
      repsMin: _reqInt(_repsMinCtrl.text, 'Reps min', min: 1),
      repsMax: _reqInt(_repsMaxCtrl.text, 'Reps max', min: 1),
      targetLoad: _optDouble(_loadCtrl.text),
      unit: _unit,
    ),
    PrescriptionType.pct1rm => Pct1RmPrescription(
      sets: _reqInt(_setsCtrl.text, 'Sets', min: 1),
      repsMin: _reqInt(_repsMinCtrl.text, 'Reps min', min: 1),
      repsMax: _reqInt(_repsMaxCtrl.text, 'Reps max', min: 1),
      pct1rm: _reqDouble(_pctCtrl.text, '%1RM', min: 1, max: 125) / 100.0,
      targetRpe: _optDouble(_rpeCtrl.text),
    ),
    PrescriptionType.rpeRir => RpeRirPrescription(
      sets: _reqInt(_setsCtrl.text, 'Sets', min: 1),
      repsMin: _reqInt(_repsMinCtrl.text, 'Reps min', min: 1),
      repsMax: _reqInt(_repsMaxCtrl.text, 'Reps max', min: 1),
      targetRpe: _reqDouble(_rpeCtrl.text, 'Target RPE', min: 1, max: 10),
      targetRir: _optInt(_rirCtrl.text),
    ),
    PrescriptionType.timeInterval => TimeIntervalPrescription(
      rounds: _reqInt(_roundsCtrl.text, 'Rounds', min: 1),
      workSeconds: _reqInt(_workSecCtrl.text, 'Work (s)', min: 1),
      restSeconds: _reqInt(_restWorkSecCtrl.text, 'Rest (s)', min: 0),
      targetCalories: _optInt(_caloriesCtrl.text),
      targetWatts: _optInt(_wattsCtrl.text),
    ),
    PrescriptionType.distancePace => DistancePacePrescription(
      intervals: _reqInt(_intervalsCtrl.text, 'Intervals', min: 1),
      distanceMeters: _reqDouble(
        _distanceCtrl.text,
        'Distance (m)',
        min: 1,
        max: 50000,
      ),
      targetPaceSecPer500m: _optDouble(_paceCtrl.text),
    ),
    PrescriptionType.holdBreath => HoldBreathPrescription(
      sets: _reqInt(_setsCtrl.text, 'Sets', min: 1),
      holdSeconds: _reqInt(_holdSecCtrl.text, 'Hold (s)', min: 1),
      unilateral: _unilateral,
      breathCadence: _optNonEmpty(_cadenceCtrl.text),
    ),
    PrescriptionType.drillQuality => DrillQualityPrescription(
      sets: _reqInt(_setsCtrl.text, 'Sets', min: 1),
      attemptsPerSet: _reqInt(_attemptsCtrl.text, 'Attempts', min: 1),
      focusCue: _focusCueCtrl.text.trim(),
    ),
  };

  TierScalingOverride _buildTierOverride(_TierDraft draft) {
    final targetType = draft.prescriptionType ?? _type;
    final patch = <String, Object?>{};

    final primary = _optInt(draft.setsCtrl.text);
    final secondary = _optInt(draft.repsMinCtrl.text);
    final tertiary = _optInt(draft.repsMaxCtrl.text);
    final val = _optDouble(draft.valueCtrl.text);

    switch (targetType) {
      case PrescriptionType.pct1rm:
        if (primary != null) patch['sets'] = primary;
        if (secondary != null) patch['reps_min'] = secondary;
        if (tertiary != null) patch['reps_max'] = tertiary;
        if (val != null) patch['pct_1rm'] = val / 100.0;
      case PrescriptionType.rpeRir:
        if (primary != null) patch['sets'] = primary;
        if (secondary != null) patch['reps_min'] = secondary;
        if (tertiary != null) patch['reps_max'] = tertiary;
        if (val != null) patch['target_rpe'] = val;
      case PrescriptionType.loadReps:
        if (primary != null) patch['sets'] = primary;
        if (secondary != null) patch['reps_min'] = secondary;
        if (tertiary != null) patch['reps_max'] = tertiary;
        if (val != null) patch['target_load'] = val;
      case PrescriptionType.timeInterval:
        if (primary != null) patch['rounds'] = primary;
        if (secondary != null) patch['work_sec'] = secondary;
        if (tertiary != null) patch['rest_sec'] = tertiary;
        if (val != null) patch['target_calories'] = val.round();
      case PrescriptionType.distancePace:
        if (primary != null) patch['intervals'] = primary;
        final dist = _optDouble(draft.repsMinCtrl.text);
        if (dist != null) patch['distance_m'] = dist;
        if (val != null) patch['target_pace_sec_500m'] = val;
      case PrescriptionType.holdBreath:
        if (primary != null) patch['sets'] = primary;
        if (secondary != null) patch['hold_sec'] = secondary;
      case PrescriptionType.drillQuality:
        if (primary != null) patch['sets'] = primary;
        if (secondary != null) patch['attempts_per_set'] = secondary;
    }

    return TierScalingOverride(
      prescriptionType: draft.prescriptionType,
      exerciseId: draft.exerciseId,
      restSeconds: _optInt(draft.restSecondsCtrl.text),
      tempo: _optNonEmpty(draft.tempoCtrl.text),
      prescriptionPatch: patch,
    );
  }

  int _initialSets(Prescription? rx) => switch (rx) {
    LoadRepsPrescription(:final sets) => sets,
    Pct1RmPrescription(:final sets) => sets,
    RpeRirPrescription(:final sets) => sets,
    HoldBreathPrescription(:final sets) => sets,
    DrillQualityPrescription(:final sets) => sets,
    _ => 4,
  };

  int _initialRepsMin(Prescription? rx) => switch (rx) {
    LoadRepsPrescription(:final repsMin) => repsMin,
    Pct1RmPrescription(:final repsMin) => repsMin,
    RpeRirPrescription(:final repsMin) => repsMin,
    _ => 5,
  };

  int _initialRepsMax(Prescription? rx) => switch (rx) {
    LoadRepsPrescription(:final repsMax) => repsMax,
    Pct1RmPrescription(:final repsMax) => repsMax,
    RpeRirPrescription(:final repsMax) => repsMax,
    _ => 5,
  };

  int _reqInt(String text, String label, {required int min}) {
    final parsed = int.tryParse(text.trim());
    if (parsed == null || parsed < min) {
      throw FormatException('$label must be an integer >= $min.');
    }
    return parsed;
  }

  int? _optInt(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      throw FormatException('Invalid integer: "$trimmed".');
    }
    return parsed;
  }

  double _reqDouble(
    String text,
    String label, {
    required double min,
    required double max,
  }) {
    final parsed = double.tryParse(text.trim());
    if (parsed == null || !parsed.isFinite || parsed < min || parsed > max) {
      throw FormatException('$label must be between $min and $max.');
    }
    return parsed;
  }

  double? _optDouble(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Invalid number: "$trimmed".');
    }
    return parsed;
  }

  String? _optNonEmpty(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
