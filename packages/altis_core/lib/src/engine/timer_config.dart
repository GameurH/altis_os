import 'package:meta/meta.dart';

/// Polymorphic timer configuration stored in `workout_blocks.timer_config` JSONB.
@immutable
sealed class BlockTimerConfig {
  const BlockTimerConfig({this.schemaVersion = 1});

  final int schemaVersion;
  String get mode;

  Map<String, Object?> toJson();

  static BlockTimerConfig fromJson(Map<String, Object?> json) {
    final version = (json['schema_v'] as num?)?.toInt();
    if (version != 1) {
      throw FormatException('Unsupported timer_config schema_v: $version');
    }
    return switch (json['mode']) {
      'rest_countdown' => RestCountdownTimer(
        schemaVersion: version!,
        restSeconds: (json['rest_sec'] as num).toInt(),
      ),
      'emom' => EmomTimer(
        schemaVersion: version!,
        intervalSeconds: (json['interval_sec'] as num).toInt(),
        rounds: (json['rounds'] as num).toInt(),
      ),
      'amrap' => AmrapTimer(
        schemaVersion: version!,
        durationSeconds: (json['duration_sec'] as num).toInt(),
      ),
      'for_time' => ForTimeTimer(
        schemaVersion: version!,
        timeCapSeconds: (json['time_cap_sec'] as num).toInt(),
      ),
      'interval' => IntervalTimer(
        schemaVersion: version!,
        workSeconds: (json['work_sec'] as num).toInt(),
        restSeconds: (json['rest_sec'] as num).toInt(),
        rounds: (json['rounds'] as num).toInt(),
      ),
      final other => throw FormatException('Unknown timer mode: $other'),
    };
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
