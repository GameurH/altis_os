library altis_analytics;

/// Coach triage status derived from non-medical adherence and readiness/sRPE signals.
enum AthleteTriageFlag { nominal, missedSessions, fatigueDivergence }

final class ReadinessTriageEvaluator {
  const ReadinessTriageEvaluator();

  AthleteTriageFlag evaluate({
    required int missedSessionsLast7d,
    required double? avgReadinessLast7d,
    required double? avgSessionRpeLast7d,
  }) {
    if (missedSessionsLast7d >= 2) {
      return AthleteTriageFlag.missedSessions;
    }
    if (avgReadinessLast7d != null &&
        avgSessionRpeLast7d != null &&
        avgReadinessLast7d <= 2.5 &&
        avgSessionRpeLast7d >= 8.0) {
      return AthleteTriageFlag.fatigueDivergence;
    }
    return AthleteTriageFlag.nominal;
  }
}
