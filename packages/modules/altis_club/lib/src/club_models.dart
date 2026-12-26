import 'package:altis_core/altis_core.dart';
import 'package:meta/meta.dart';

/// Canonical `public.clubs` tenant profile mirroring Postgres schema.
@immutable
final class ClubProfile {
  const ClubProfile({
    required this.id,
    required this.slug,
    required this.name,
    required this.disciplineProfile,
    required this.defaultUnit,
    this.roundingKg = 2.5,
    this.roundingLb = 5.0,
    this.updatedAt,
  }) : assert(roundingKg > 0 && roundingLb > 0);

  final String id;
  final String slug;
  final String name;
  final String disciplineProfile;
  final WeightUnit defaultUnit;
  final double roundingKg;
  final double roundingLb;
  final DateTime? updatedAt;

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'slug': slug,
    'name': name,
    'discipline_profile': disciplineProfile,
    'default_unit': defaultUnit.wireValue,
    'settings': <String, Object?>{
      'schema_v': 1,
      'rounding_kg': roundingKg,
      'rounding_lb': roundingLb,
    },
  };

  static ClubProfile fromJson(Map<String, Object?> json) {
    final id = _reqStr(json, 'id');
    final slug = _reqStr(json, 'slug');
    final name = _reqStr(json, 'name');
    final disciplineProfile = _reqStr(json, 'discipline_profile');
    final unit = _parseUnit(_reqStr(json, 'default_unit'));

    final settings = _reqMap(json, 'settings');
    final schemaVersion = _reqInt(settings, 'schema_v');
    if (schemaVersion != 1) {
      throw FormatException(
        'Unsupported clubs.settings schema_v: $schemaVersion',
      );
    }

    final roundingKg = _optPositiveDouble(settings, 'rounding_kg') ?? 2.5;
    final roundingLb = _optPositiveDouble(settings, 'rounding_lb') ?? 5.0;

    return ClubProfile(
      id: id,
      slug: slug,
      name: name,
      disciplineProfile: disciplineProfile,
      defaultUnit: unit,
      roundingKg: roundingKg,
      roundingLb: roundingLb,
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

/// Multi-discipline S&C / Hybrid club training group contract (`public.training_groups`).
@immutable
final class TrainingGroupSummary {
  const TrainingGroupSummary({
    required this.id,
    required this.clubId,
    required this.name,
    required this.disciplineTag,
    required this.supportedTiers,
    this.isArchived = false,
    this.updatedAt,
  });

  final String id;
  final String clubId;
  final String name;
  final String disciplineTag;
  final List<ScalingTier> supportedTiers;
  final bool isArchived;
  final DateTime? updatedAt;

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'name': name,
    'discipline_tag': disciplineTag,
    'tier_schema': <String, Object?>{
      'schema_v': 1,
      'tiers': supportedTiers.map((t) => t.wireValue).toList(growable: false),
    },
    'is_archived': isArchived,
  };

  static TrainingGroupSummary fromJson(Map<String, Object?> json) {
    final tierSchema = _reqMap(json, 'tier_schema');
    final schemaVersion = _reqInt(tierSchema, 'schema_v');
    if (schemaVersion != 1) {
      throw FormatException(
        'Unsupported training_groups.tier_schema schema_v: $schemaVersion',
      );
    }
    final rawTiers = tierSchema['tiers'];
    if (rawTiers is! List || rawTiers.isEmpty) {
      throw const FormatException(
        'training_groups.tier_schema.tiers must be a non-empty list',
      );
    }
    final tiers = <ScalingTier>[];
    for (final entry in rawTiers) {
      if (entry is! String) {
        throw const FormatException(
          'training_groups.tier_schema.tiers entries must be strings',
        );
      }
      tiers.add(ScalingTier.fromWire(entry));
    }

    return TrainingGroupSummary(
      id: _reqStr(json, 'id'),
      clubId: _reqStr(json, 'club_id'),
      name: _reqStr(json, 'name'),
      disciplineTag: _reqStr(json, 'discipline_tag'),
      supportedTiers: List<ScalingTier>.unmodifiable(tiers),
      isArchived: _optBool(json, 'is_archived'),
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

/// Canonical `public.group_memberships` roster entry.
@immutable
final class GroupMemberRecord {
  const GroupMemberRecord({
    required this.id,
    required this.clubId,
    required this.groupId,
    required this.userId,
    required this.groupRole,
    required this.assignedTier,
    this.joinedAt,
  });

  final String id;
  final String clubId;
  final String groupId;
  final String userId;
  final GroupRole groupRole;
  final ScalingTier assignedTier;
  final DateTime? joinedAt;

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'group_id': groupId,
    'user_id': userId,
    'group_role': groupRole.wireValue,
    'assigned_tier': assignedTier.wireValue,
    if (joinedAt != null) 'joined_at': joinedAt!.toUtc().toIso8601String(),
  };

  static GroupMemberRecord fromJson(Map<String, Object?> json) =>
      GroupMemberRecord(
        id: _reqStr(json, 'id'),
        clubId: _reqStr(json, 'club_id'),
        groupId: _reqStr(json, 'group_id'),
        userId: _reqStr(json, 'user_id'),
        groupRole: GroupRole.fromWire(_reqStr(json, 'group_role')),
        assignedTier: ScalingTier.fromWire(_reqStr(json, 'assigned_tier')),
        joinedAt: _optDateTime(json, 'joined_at'),
      );
}

/// Versioned coaching cues payload stored in `public.exercises.cues`.
@immutable
final class ExerciseCues {
  const ExerciseCues({this.schemaVersion = 1, this.bullets = const <String>[]});

  final int schemaVersion;
  final List<String> bullets;

  Map<String, Object?> toJson() => <String, Object?>{
    'schema_v': schemaVersion,
    'bullets': bullets,
  };

  static ExerciseCues fromJson(Map<String, Object?> json) {
    final version = _reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported exercises.cues schema_v: $version');
    }
    final rawBullets = json['bullets'];
    if (rawBullets is! List) {
      throw const FormatException('exercises.cues.bullets must be a list');
    }
    final bullets = <String>[];
    for (final entry in rawBullets) {
      if (entry is! String) {
        throw const FormatException(
          'exercises.cues.bullets entries must be strings',
        );
      }
      final trimmed = entry.trim();
      if (trimmed.isNotEmpty) {
        bullets.add(trimmed);
      }
    }
    return ExerciseCues(
      schemaVersion: version,
      bullets: List<String>.unmodifiable(bullets),
    );
  }
}

/// Canonical `public.exercises` model covering global read-only seeds (`clubId == null`)
/// and club-owned exercises.
@immutable
final class ExerciseItem {
  const ExerciseItem({
    required this.id,
    required this.clubId,
    required this.name,
    required this.movementPattern,
    this.equipment = const <String>[],
    this.cues = const ExerciseCues(),
    this.mediaObjectPath,
    this.isRecoveryMovement = false,
    this.updatedAt,
  });

  static final RegExp _traversalPattern = RegExp(r'(^|/)\.\.(/|$)');

  final String id;
  final String? clubId;
  final String name;
  final String movementPattern;
  final List<String> equipment;
  final ExerciseCues cues;
  final String? mediaObjectPath;
  final bool isRecoveryMovement;
  final DateTime? updatedAt;

  bool get isGlobalSeed => clubId == null;

  /// Validates that a non-null Storage object path is scoped inside `<clubId>/`
  /// without path traversal segments, matching `private.storage_club_role`.
  static String? validateMediaObjectPath(String? path, String clubId) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('media_object_path must not be empty');
    }
    if (trimmed.startsWith('/') ||
        _traversalPattern.hasMatch(trimmed) ||
        trimmed.contains('\\')) {
      throw FormatException(
        'Unsafe media_object_path "$trimmed": path traversal is forbidden',
      );
    }
    final expectedPrefix = '$clubId/';
    if (!trimmed.startsWith(expectedPrefix) ||
        trimmed.length <= expectedPrefix.length) {
      throw FormatException(
        'media_object_path "$trimmed" must be prefixed with "$expectedPrefix"',
      );
    }
    return trimmed;
  }

  Map<String, Object?> toRowJson() => <String, Object?>{
    'id': id,
    'club_id': clubId,
    'name': name,
    'movement_pattern': movementPattern,
    'equipment': equipment,
    'cues': cues.toJson(),
    'media_object_path': mediaObjectPath,
    'is_recovery_movement': isRecoveryMovement,
  };

  static ExerciseItem fromJson(Map<String, Object?> json) {
    final clubId = _optStr(json, 'club_id', allowEmpty: false);
    final rawEquipment = json['equipment'];
    final equipment = <String>[];
    if (rawEquipment != null) {
      if (rawEquipment is! List) {
        throw const FormatException('exercises.equipment must be a list');
      }
      for (final item in rawEquipment) {
        if (item is! String) {
          throw const FormatException(
            'exercises.equipment entries must be strings',
          );
        }
        final trimmed = item.trim();
        if (trimmed.isNotEmpty) {
          equipment.add(trimmed);
        }
      }
    }

    final rawMediaPath = _optStr(json, 'media_object_path', allowEmpty: false);
    final mediaObjectPath = (rawMediaPath != null && clubId != null)
        ? validateMediaObjectPath(rawMediaPath, clubId)
        : rawMediaPath;

    return ExerciseItem(
      id: _reqStr(json, 'id'),
      clubId: clubId,
      name: _reqStr(json, 'name'),
      movementPattern: _reqStr(json, 'movement_pattern'),
      equipment: List<String>.unmodifiable(equipment),
      cues: ExerciseCues.fromJson(_reqMap(json, 'cues')),
      mediaObjectPath: mediaObjectPath,
      isRecoveryMovement: _optBool(json, 'is_recovery_movement'),
      updatedAt: _optDateTime(json, 'updated_at'),
    );
  }
}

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

int _reqInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is double && value.isFinite && value == value.truncateToDouble()) {
    return value.toInt();
  }
  throw FormatException('Missing or invalid int key "$key"');
}

double? _optPositiveDouble(Map<String, Object?> json, String key) {
  final raw = json[key];
  if (raw == null) return null;
  final double? value;
  if (raw is num) {
    value = raw.toDouble();
  } else {
    throw FormatException('Invalid numeric key "$key"');
  }
  if (!value.isFinite || value <= 0) {
    throw FormatException('Key "$key" must be finite and > 0, got $value');
  }
  return value;
}

bool _optBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return false;
  if (value is bool) return value;
  throw FormatException('Invalid bool key "$key"');
}

Map<String, Object?> _reqMap(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  throw FormatException('Missing or invalid map key "$key"');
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

WeightUnit _parseUnit(String wire) => switch (wire) {
  'kg' => WeightUnit.kg,
  'lb' => WeightUnit.lb,
  _ => throw FormatException('Invalid default_unit: $wire'),
};
