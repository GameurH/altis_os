import 'package:meta/meta.dart';

import '../domain/json_validation.dart';

/// Polymorphic timer configuration stored in `workout_blocks.timer_config` JSONB.
@immutable
sealed class BlockTimerConfig {
  const BlockTimerConfig({this.schemaVersion = 1});

  final int schemaVersion;
  String get mode;

  Map<String, Object?> toJson();

  static BlockTimerConfig fromJson(Map<String, Object?> json) {
    final version = JsonValidation.reqInt(json, 'schema_v');
    if (version != 1) {
      throw FormatException('Unsupported timer_config schema_v: $version');
    }
    return switch (JsonValidation.reqStr(json, 'mode')) {
      'rest_countdown' => _parseRest(json, version),
      'emom' => _parseEmom(json, version),
      'amrap' => _parseAmrap(json, version),
      'for_time' => _parseForTime(json, version),
      'interval' => _parseInterval(json, version),
      final other => throw FormatException('Unknown timer mode: $other'),
    };
  }

  static RestCountdownTimer _parseRest(Map<String, Object?> json, int version) {
    JsonValidation.rejectUnknownKeys(json, const {
      'schema_v',
      'mode',
      'rest_sec',
    }, 'RestCountdownTimer');
    return RestCountdownTimer(
      schemaVersion: version,
      restSeconds: JsonValidation.reqInt(json, 'rest_sec', min: 1),
    );
  }

  static EmomTimer _parseEmom(Map<String, Object?> json, int version) {
    JsonValidation.rejectUnknownKeys(json, const {
      'schema_v',
      'mode',
      'interval_sec',
      'rounds',
    }, 'EmomTimer');
    return EmomTimer(
      schemaVersion: version,
      intervalSeconds: JsonValidation.reqInt(json, 'interval_sec', min: 1),
      rounds: JsonValidation.reqInt(json, 'rounds', min: 1),
    );
  }

  static AmrapTimer _parseAmrap(Map<String, Object?> json, int version) {
    JsonValidation.rejectUnknownKeys(json, const {
      'schema_v',
      'mode',
      'duration_sec',
    }, 'AmrapTimer');
    return AmrapTimer(
      schemaVersion: version,
      durationSeconds: JsonValidation.reqInt(json, 'duration_sec', min: 1),
    );
  }

  static ForTimeTimer _parseForTime(Map<String, Object?> json, int version) {
    JsonValidation.rejectUnknownKeys(json, const {
      'schema_v',
      'mode',
      'time_cap_sec',
    }, 'ForTimeTimer');
    return ForTimeTimer(
      schemaVersion: version,
      timeCapSeconds: JsonValidation.reqInt(json, 'time_cap_sec', min: 1),
    );
  }

  static IntervalTimer _parseInterval(Map<String, Object?> json, int version) {
    JsonValidation.rejectUnknownKeys(json, const {
      'schema_v',
      'mode',
      'work_sec',
      'rest_sec',
      'rounds',
    }, 'IntervalTimer');
    return IntervalTimer(
      schemaVersion: version,
      workSeconds: JsonValidation.reqInt(json, 'work_sec', min: 1),
      restSeconds: JsonValidation.reqInt(json, 'rest_sec', min: 0),
      rounds: JsonValidation.reqInt(json, 'rounds', min: 1),
    );
  }
}

final class RestCountdownTimer extends BlockTimerConfig {
  const RestCountdownTimer({required this.restSeconds, super.schemaVersion});
  final int restSeconds;

  @override
  String get mode => 'rest_countdown';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'mode': mode,
    'rest_sec': restSeconds,
  };
}

final class EmomTimer extends BlockTimerConfig {
  const EmomTimer({
    required this.intervalSeconds,
    required this.rounds,
    super.schemaVersion,
  });

  final int intervalSeconds;
  final int rounds;

  @override
  String get mode => 'emom';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'mode': mode,
    'interval_sec': intervalSeconds,
    'rounds': rounds,
  };
}

final class AmrapTimer extends BlockTimerConfig {
  const AmrapTimer({required this.durationSeconds, super.schemaVersion});
  final int durationSeconds;

  @override
  String get mode => 'amrap';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'mode': mode,
    'duration_sec': durationSeconds,
  };
}

final class ForTimeTimer extends BlockTimerConfig {
  const ForTimeTimer({required this.timeCapSeconds, super.schemaVersion});
  final int timeCapSeconds;

  @override
  String get mode => 'for_time';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'mode': mode,
    'time_cap_sec': timeCapSeconds,
  };
}

final class IntervalTimer extends BlockTimerConfig {
  const IntervalTimer({
    required this.workSeconds,
    required this.restSeconds,
    required this.rounds,
    super.schemaVersion,
  });

  final int workSeconds;
  final int restSeconds;
  final int rounds;

  @override
  String get mode => 'interval';

  @override
  Map<String, Object?> toJson() => {
    'schema_v': schemaVersion,
    'mode': mode,
    'work_sec': workSeconds,
    'rest_sec': restSeconds,
    'rounds': rounds,
  };
}
