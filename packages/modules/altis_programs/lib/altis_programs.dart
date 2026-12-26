library altis_programs;

import 'package:altis_core/altis_core.dart';

/// Canonical draft/published program header spanning all 5 training categories.
final class ProgramTrackSummary {
  const ProgramTrackSummary({
    required this.id,
    required this.clubId,
    required this.title,
    required this.category,
    required this.version,
  });

  final String id;
  final String clubId;
  final String title;
  final ProgramCategory category;
  final int version;

  bool get requiresNonMedicalAck => category.requiresNonMedicalBoundary;
}
