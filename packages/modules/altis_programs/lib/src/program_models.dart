import 'package:altis_core/altis_core.dart';
import 'package:meta/meta.dart';

/// Lifecycle status mirroring `public.programs.status` CHECK constraint.
enum ProgramStatus {
  draft('draft'),
  published('published'),
  archived('archived');

  const ProgramStatus(this.wireValue);
  final String wireValue;

  static ProgramStatus fromWire(String value) =>
      ProgramStatus.values.firstWhere(
        (status) => status.wireValue == value,
        orElse: () => throw FormatException('Unknown ProgramStatus: $value'),
      );
}

/// Canonical draft/published program header spanning all 5 training categories
/// (`public.programs`).
@immutable
final class ProgramTrackSummary {
  const ProgramTrackSummary({
    required this.id,
    required this.clubId,
    required this.title,
    required this.category,
    required this.version,
    this.description = '',
    this.status = ProgramStatus.draft,
    bool? requiresNonMedicalAck,
    this.updatedAt,
  }) : assert(version >= 1),
       _requiresNonMedicalAck = requiresNonMedicalAck ?? false;

  final String id;
  final String clubId;
  final String title;
  final ProgramCategory category;
  final int version;
  final String description;
  final ProgramStatus status;
  final bool _requiresNonMedicalAck;
  final DateTime? updatedAt;

  /// Always `true` for `mobility_recovery` programs or once acknowledged for
  /// mixed-modality tracks containing recovery blocks/holds.
  bool get requiresNonMedicalAck =>
      _requiresNonMedicalAck || category.requiresNonMedicalBoundary;

  ProgramTrackSummary copyWith({
    String? title,
    ProgramCategory? category,
    int? version,
    String? description,
    ProgramStatus? status,
    bool? requiresNonMedicalAck,
    DateTime? updatedAt,
  }) {
    final nextCategory = category ?? this.category;
    final nextAck = requiresNonMedicalAck ?? _requiresNonMedicalAck;
    return ProgramTrackSummary(
      id: id,
      clubId: clubId,
      title: title ?? this.title,
      category: nextCategory,
      version: version ?? this.version,
      description: description ?? this.description,
      status: status ?? this.status,
      requiresNonMedicalAck: nextAck || nextCategory.requiresNonMedicalBoundary,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Exact Postgres `public.programs` column payload.
  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'category': category.wireValue,
    'title': title,
    'description': description,
    'requires_non_medical_ack': requiresNonMedicalAck,
    'version': version,
    'status': status.wireValue,
  };

  static ProgramTrackSummary fromJson(Map<String, Object?> json) {
    final category = ProgramCategory.fromWire(_reqStr(json, 'category'));
    final rawAck = json['requires_non_medical_ack'];
    final ack = rawAck == null
        ? false
        : (rawAck is bool
              ? rawAck
              : throw const FormatException(
                  'Invalid bool key "requires_non_medical_ack"',
                ));
    if (category.requiresNonMedicalBoundary && !ack) {
      throw const FormatException(
        'mobility_recovery programs must enforce requires_non_medical_ack = true',
      );
    }

    final rawStatus = _optStr(json, 'status', allowEmpty: false);
    final version = _reqInt(json, 'version', min: 1);

    return ProgramTrackSummary(
      id: _reqStr(json, 'id'),
      clubId: _reqStr(json, 'club_id'),
      title: _reqStr(json, 'title'),
      category: category,
      version: version,
      description: _optStr(json, 'description') ?? '',
      status: rawStatus == null
          ? ProgramStatus.draft
          : ProgramStatus.fromWire(rawStatus),
      requiresNonMedicalAck: ack,
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

/// Ordered mesocycle/training week inside a program (`public.program_weeks`).
@immutable
final class ProgramWeek {
  const ProgramWeek({
    required this.id,
    required this.clubId,
    required this.programId,
    required this.weekNumber,
    this.phaseLabel = 'Accumulation',
    this.deloadFactor = 1.0,
    this.updatedAt,
  }) : assert(weekNumber >= 1 && deloadFactor > 0 && deloadFactor <= 1.50);

  final String id;
  final String clubId;
  final String programId;
  final int weekNumber;
  final String phaseLabel;
  final double deloadFactor;
  final DateTime? updatedAt;

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'program_id': programId,
    'week_number': weekNumber,
    'phase_label': phaseLabel,
    'deload_factor': deloadFactor,
  };

  static ProgramWeek fromJson(Map<String, Object?> json) {
    final deloadFactor = _reqDouble(
      json,
      'deload_factor',
      allowNumericString: true,
    );
    LoadCalculator.validateDeloadFactor(deloadFactor);

    return ProgramWeek(
      id: _reqStr(json, 'id'),
      clubId: _reqStr(json, 'club_id'),
      programId: _reqStr(json, 'program_id'),
      weekNumber: _reqInt(json, 'week_number', min: 1),
      phaseLabel: _optStr(json, 'phase_label') ?? 'Accumulation',
      deloadFactor: deloadFactor,
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

/// Assignment linking a program to a Training Group (`public.program_assignments`).
@immutable
final class ProgramAssignment {
  const ProgramAssignment({
    required this.id,
    required this.clubId,
    required this.programId,
    required this.groupId,
    required this.startsOn,
    this.endsOn,
    this.activeWeekOffset = 0,
    this.updatedAt,
  });

  final String id;
  final String clubId;
  final String programId;
  final String groupId;
  final String startsOn;
  final String? endsOn;
  final int activeWeekOffset;
  final DateTime? updatedAt;

  /// Validates an ISO calendar date (`YYYY-MM-DD`) and optional range ordering.
  static void validateDateRange({required String startsOn, String? endsOn}) {
    final start = parseIsoDate(startsOn, fieldName: 'starts_on');
    if (endsOn != null) {
      final end = parseIsoDate(endsOn, fieldName: 'ends_on');
      if (end.isBefore(start)) {
        throw FormatException(
          'ends_on ($endsOn) must be on or after starts_on ($startsOn)',
        );
      }
    }
  }

  /// Strict `YYYY-MM-DD` calendar date parser rejecting invalid dates (e.g., `2026-02-30`).
  static DateTime parseIsoDate(String value, {required String fieldName}) {
    final match = _isoDatePattern.firstMatch(value);
    if (match == null) {
      throw FormatException('Key "$fieldName" must be a valid YYYY-MM-DD date');
    }
    final parts = value.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    final parsed = DateTime.utc(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException(
        'Key "$fieldName" is not a valid calendar date: $value',
      );
    }
    return parsed;
  }

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'program_id': programId,
    'group_id': groupId,
    'starts_on': startsOn,
    if (endsOn != null) 'ends_on': endsOn,
    'active_week_offset': activeWeekOffset,
  };

  static ProgramAssignment fromJson(Map<String, Object?> json) {
    final startsOn = _reqStr(json, 'starts_on');
    final endsOn = _optStr(json, 'ends_on', allowEmpty: false);
    validateDateRange(startsOn: startsOn, endsOn: endsOn);

    return ProgramAssignment(
      id: _reqStr(json, 'id'),
      clubId: _reqStr(json, 'club_id'),
      programId: _reqStr(json, 'program_id'),
      groupId: _reqStr(json, 'group_id'),
      startsOn: startsOn,
      endsOn: endsOn,
      activeWeekOffset: _optInt(json, 'active_week_offset') ?? 0,
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

/// Hydrated view of one Program Week with its assigned groups and ordered daily templates.
@immutable
final class ProgramWeekAggregate {
  ProgramWeekAggregate({
    required this.program,
    required this.week,
    required List<ProgramAssignment> assignments,
    required List<WorkoutTemplate> templates,
  }) : assignments = List<ProgramAssignment>.unmodifiable(assignments),
       templates = List<WorkoutTemplate>.unmodifiable(
         <WorkoutTemplate>[...templates]
           ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek)),
       );

  final ProgramTrackSummary program;
  final ProgramWeek week;
  final List<ProgramAssignment> assignments;
  final List<WorkoutTemplate> templates;

  Set<String> get assignedGroupIds => assignments.map((a) => a.groupId).toSet();

  Map<int, List<WorkoutTemplate>> get templatesByDay {
    final grouped = <int, List<WorkoutTemplate>>{};
    for (final template in templates) {
      grouped
          .putIfAbsent(template.dayOfWeek, () => <WorkoutTemplate>[])
          .add(template);
    }
    return Map<int, List<WorkoutTemplate>>.unmodifiable(
      grouped.map(
        (day, list) => MapEntry(day, List<WorkoutTemplate>.unmodifiable(list)),
      ),
    );
  }

  /// True if the program itself is `mobility_recovery`/acknowledged OR any
  /// template contains a `mobility_flow` block or `hold_breath` prescription.
  bool get requiresNonMedicalBoundary =>
      program.requiresNonMedicalAck ||
      templates.any((t) => t.requiresNonMedicalBoundary);

  ResolvedWorkoutTemplate previewTemplate({
    required WorkoutTemplate template,
    required ScalingTier tier,
    required WeightUnit unit,
    Map<String, double> oneRepMaxByExerciseId = const <String, double>{},
    double? roundingIncrement,
  }) => ScalingResolver.resolveTemplate(
    template: template,
    tier: tier,
    unit: unit,
    oneRepMaxByExerciseId: oneRepMaxByExerciseId,
    roundingIncrement: roundingIncrement,
    deloadFactor: week.deloadFactor,
  );

  ProgramWeekAggregate copyWith({
    ProgramTrackSummary? program,
    ProgramWeek? week,
    List<ProgramAssignment>? assignments,
    List<WorkoutTemplate>? templates,
  }) => ProgramWeekAggregate(
    program: program ?? this.program,
    week: week ?? this.week,
    assignments: assignments ?? this.assignments,
    templates: templates ?? this.templates,
  );
}

final RegExp _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String _reqStr(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Missing or invalid non-empty string key "$key"');
}

String? _optStr(
  Map<String, Object?> json,
  String key, {
  bool allowEmpty = true,
}) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Invalid string key "$key"');
  }
  if (!allowEmpty && value.trim().isEmpty) {
    throw FormatException('Key "$key" must not be empty');
  }
  return value;
}

int _reqInt(Map<String, Object?> json, String key, {int? min}) {
  final value = _parseInt(json[key], key);
  if (min != null && value < min) {
    throw FormatException('Key "$key" must be >= $min, got $value');
  }
  return value;
}

int? _optInt(Map<String, Object?> json, String key) {
  final raw = json[key];
  if (raw == null) return null;
  return _parseInt(raw, key);
}

int _parseInt(Object? raw, String key) {
  if (raw is int) return raw;
  if (raw is double && raw.isFinite && raw == raw.truncateToDouble()) {
    return raw.toInt();
  }
  throw FormatException('Missing or invalid int key "$key"');
}

double _reqDouble(
  Map<String, Object?> json,
  String key, {
  bool allowNumericString = false,
}) {
  final raw = json[key];
  double? value;
  if (raw is num) {
    value = raw.toDouble();
  } else if (allowNumericString && raw is String) {
    value = double.tryParse(raw.trim());
  }
  if (value == null || !value.isFinite) {
    throw FormatException('Missing or invalid finite double key "$key"');
  }
  return value;
}

DateTime? _optDateTime(Map<String, Object?> json, String key) {
  final raw = _optStr(json, key, allowEmpty: false);
  if (raw == null) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw FormatException('Key "$key" must be a valid ISO-8601 timestamp');
  }
  return parsed.toUtc();
}
