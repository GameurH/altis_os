import 'enums.dart';

/// Strict, release-safe JSON parsing helpers for `packages/altis_core`.
/// Always throw [FormatException] on malformed input (never raw `TypeError` or
/// `UnsupportedError`, and never silently coerce invalid numbers or units).
abstract final class JsonValidation {
  static final RegExp _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static String reqStr(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Missing or invalid non-empty string key "$key"');
  }

  static String? optStr(
    Map<String, Object?> json,
    String key, {
    bool allowEmpty = true,
  }) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('Invalid string key "$key"');
    }
    if (!allowEmpty && value.isEmpty) {
      throw FormatException('Key "$key" must not be empty');
    }
    return value;
  }

  static String reqIsoDate(Map<String, Object?> json, String key) {
    final value = reqStr(json, key);
    if (!_isoDatePattern.hasMatch(value)) {
      throw FormatException('Key "$key" must be a valid YYYY-MM-DD date');
    }
    final parts = value.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    final parsed = DateTime.utc(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Key "$key" is not a valid calendar date: $value');
    }
    return value;
  }

  static DateTime reqDateTime(Map<String, Object?> json, String key) {
    final raw = reqStr(json, key);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw FormatException('Key "$key" must be a valid ISO-8601 timestamp');
    }
    return parsed.toUtc();
  }

  static DateTime? optDateTime(Map<String, Object?> json, String key) {
    final raw = optStr(json, key, allowEmpty: false);
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw FormatException('Key "$key" must be a valid ISO-8601 timestamp');
    }
    return parsed.toUtc();
  }

  static int reqInt(
    Map<String, Object?> json,
    String key, {
    int? min,
    int? max,
  }) {
    final value = _parseStrictInt(json[key], key);
    _checkIntRange(key, value, min: min, max: max);
    return value;
  }

  static int? optInt(
    Map<String, Object?> json,
    String key, {
    int? min,
    int? max,
  }) {
    final raw = json[key];
    if (raw == null) return null;
    final value = _parseStrictInt(raw, key);
    _checkIntRange(key, value, min: min, max: max);
    return value;
  }

  static double reqDouble(
    Map<String, Object?> json,
    String key, {
    bool allowNumericString = false,
    double? min,
    double? max,
    bool exclusiveMin = false,
  }) {
    final value = _parseStrictDouble(
      json[key],
      key,
      allowNumericString: allowNumericString,
    );
    _checkDoubleRange(
      key,
      value,
      min: min,
      max: max,
      exclusiveMin: exclusiveMin,
    );
    return value;
  }

  static double? optDouble(
    Map<String, Object?> json,
    String key, {
    bool allowNumericString = false,
    double? min,
    double? max,
    bool exclusiveMin = false,
  }) {
    final raw = json[key];
    if (raw == null) return null;
    final value = _parseStrictDouble(
      raw,
      key,
      allowNumericString: allowNumericString,
    );
    _checkDoubleRange(
      key,
      value,
      min: min,
      max: max,
      exclusiveMin: exclusiveMin,
    );
    return value;
  }

  static bool reqBool(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is bool) return value;
    throw FormatException('Missing or invalid bool key "$key"');
  }

  static bool optBool(
    Map<String, Object?> json,
    String key, {
    bool defaultValue = false,
  }) {
    final value = json[key];
    if (value == null) return defaultValue;
    if (value is bool) return value;
    throw FormatException('Invalid bool key "$key"');
  }

  static Map<String, Object?> reqMap(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is Map<String, Object?>) return value;
    throw FormatException('Missing or invalid map key "$key"');
  }

  static Map<String, Object?>? optMap(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is Map<String, Object?>) return value;
    throw FormatException('Invalid map key "$key"');
  }

  static List<Object?>? optList(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is List<Object?>) return value;
    throw FormatException('Invalid list key "$key"');
  }

  static WeightUnit parseWeightUnit(
    Map<String, Object?> json, {
    String key = 'unit',
    WeightUnit defaultUnit = WeightUnit.kg,
  }) {
    final raw = json[key];
    if (raw == null) return defaultUnit;
    if (raw == WeightUnit.kg.wireValue) return WeightUnit.kg;
    if (raw == WeightUnit.lb.wireValue) return WeightUnit.lb;
    throw FormatException('Invalid WeightUnit "$raw" for key "$key"');
  }

  static void rejectUnknownKeys(
    Map<String, Object?> json,
    Set<String> allowedKeys,
    String context,
  ) {
    final unknown = json.keys.where((k) => !allowedKeys.contains(k)).toList();
    if (unknown.isNotEmpty) {
      throw FormatException('Unknown keys in $context: ${unknown.join(', ')}');
    }
  }

  static int _parseStrictInt(Object? raw, String key) {
    if (raw is int) return raw;
    if (raw is double) {
      if (raw.isFinite && raw == raw.truncateToDouble()) {
        return raw.toInt();
      }
      throw FormatException('Key "$key" must be a whole integer, got $raw');
    }
    throw FormatException('Missing or invalid int key "$key"');
  }

  static double _parseStrictDouble(
    Object? raw,
    String key, {
    required bool allowNumericString,
  }) {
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

  static void _checkIntRange(String key, int value, {int? min, int? max}) {
    if (min != null && value < min) {
      throw FormatException('Key "$key" must be >= $min, got $value');
    }
    if (max != null && value > max) {
      throw FormatException('Key "$key" must be <= $max, got $value');
    }
  }

  static void _checkDoubleRange(
    String key,
    double value, {
    double? min,
    double? max,
    required bool exclusiveMin,
  }) {
    if (min != null && (exclusiveMin ? value <= min : value < min)) {
      final op = exclusiveMin ? '>' : '>=';
      throw FormatException('Key "$key" must be $op $min, got $value');
    }
    if (max != null && value > max) {
      throw FormatException('Key "$key" must be <= $max, got $value');
    }
  }
}
