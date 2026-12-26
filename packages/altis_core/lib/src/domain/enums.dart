/// Canonical domain enums mirroring Supabase Postgres CHECK constraints.
/// Keep synchronized with `docs/Glossary.md` and `supabase/migrations/`.

enum ClubRole {
  clubOwner('club_owner'),
  headCoach('head_coach'),
  groupCoach('group_coach'),
  athlete('athlete');

  const ClubRole(this.wireValue);
  final String wireValue;

  static ClubRole fromWire(String value) => ClubRole.values.firstWhere(
    (role) => role.wireValue == value,
    orElse: () => throw FormatException('Unknown ClubRole: $value'),
  );
}

enum GroupRole {
  coach('coach'),
  athlete('athlete');

  const GroupRole(this.wireValue);
  final String wireValue;

  static GroupRole fromWire(String value) => GroupRole.values.firstWhere(
    (role) => role.wireValue == value,
    orElse: () => throw FormatException('Unknown GroupRole: $value'),
  );
}

enum ProgramCategory {
  strengthHypertrophy('strength_hypertrophy'),
  conditioningHiit('conditioning_hiit'),
  sportSkill('sport_skill'),
  mobilityRecovery('mobility_recovery'),
  periodizedHybrid('periodized_hybrid');

  const ProgramCategory(this.wireValue);
  final String wireValue;

  bool get requiresNonMedicalBoundary =>
      this == ProgramCategory.mobilityRecovery;

  static ProgramCategory fromWire(String value) =>
      ProgramCategory.values.firstWhere(
        (cat) => cat.wireValue == value,
        orElse: () => throw FormatException('Unknown ProgramCategory: $value'),
      );
}

enum BlockType {
  straightSets('straight_sets'),
  superset('superset'),
  circuit('circuit'),
  emom('emom'),
  amrap('amrap'),
  forTime('for_time'),
  interval('interval'),
  skillDrill('skill_drill'),
  mobilityFlow('mobility_flow'),
  benchmarkTest('benchmark_test');

  const BlockType(this.wireValue);
  final String wireValue;

  static BlockType fromWire(String value) => BlockType.values.firstWhere(
    (type) => type.wireValue == value,
    orElse: () => throw FormatException('Unknown BlockType: $value'),
  );
}

enum PrescriptionType {
  loadReps('load_reps'),
  pct1rm('pct_1rm'),
  rpeRir('rpe_rir'),
  timeInterval('time_interval'),
  distancePace('distance_pace'),
  holdBreath('hold_breath'),
  drillQuality('drill_quality');

  const PrescriptionType(this.wireValue);
  final String wireValue;

  static PrescriptionType fromWire(String value) =>
      PrescriptionType.values.firstWhere(
        (type) => type.wireValue == value,
        orElse: () => throw FormatException('Unknown PrescriptionType: $value'),
      );
}

enum SessionStatus {
  inProgress('in_progress', 0),
  completed('completed', 1),
  abandoned('abandoned', 1);

  const SessionStatus(this.wireValue, this.monotonicRank);
  final String wireValue;

  /// Monotonic transition rank so offline sync never regresses a completed session.
  final int monotonicRank;

  bool canTransitionTo(SessionStatus next) =>
      next.monotonicRank >= monotonicRank;

  static SessionStatus fromWire(String value) =>
      SessionStatus.values.firstWhere(
        (status) => status.wireValue == value,
        orElse: () => throw FormatException('Unknown SessionStatus: $value'),
      );
}

enum ScalingTier {
  rx('rx'),
  performance('performance'),
  foundations('foundations');

  const ScalingTier(this.wireValue);
  final String wireValue;

  static ScalingTier fromWire(String value) => ScalingTier.values.firstWhere(
    (tier) => tier.wireValue == value,
    orElse: () => throw FormatException('Unknown ScalingTier: $value'),
  );
}

enum WeightUnit {
  kg('kg', 2.5),
  lb('lb', 5.0);

  const WeightUnit(this.wireValue, this.defaultRoundingIncrement);
  final String wireValue;
  final double defaultRoundingIncrement;
}
