library altis_club;

import 'package:altis_core/altis_core.dart';

/// Multi-discipline S&C / Hybrid club training group contract.
final class TrainingGroupSummary {
  const TrainingGroupSummary({
    required this.id,
    required this.clubId,
    required this.name,
    required this.disciplineTag,
    required this.supportedTiers,
  });

  final String id;
  final String clubId;
  final String name;
  final String disciplineTag;
  final List<ScalingTier> supportedTiers;
}
