// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'altis_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AltisLocalizationsEn extends AltisLocalizations {
  AltisLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitleAthlete => 'ALTIS Athlete';

  @override
  String get appTitleCoach => 'ALTIS Coach Studio';

  @override
  String get athleteGymFloorTitle => 'ALTIS Athlete — Gym Floor';

  @override
  String get nonMedicalDisclaimer =>
      'General athletic mobility & recovery coaching only—not medical advice or clinical rehabilitation. Stop and consult a licensed clinician if you experience sharp or persistent pain.';

  @override
  String syncStatusOfflineQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets queued offline',
      one: '1 set queued offline',
    );
    return '$_temp0';
  }

  @override
  String get tierRx => 'RX';

  @override
  String get tierPerformance => 'Performance';

  @override
  String get tierFoundations => 'Foundations';

  @override
  String metricDecrease(String label) {
    return 'Decrease $label';
  }

  @override
  String metricIncrease(String label) {
    return 'Increase $label';
  }

  @override
  String get actionLogSet => 'Log Set';

  @override
  String get actionCompleteBlock => 'Complete Block';

  @override
  String setCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
    );
    return '$_temp0';
  }

  @override
  String roundCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String get timerLabelRest => 'Rest';

  @override
  String get timerLabelEmom => 'EMOM';

  @override
  String get timerLabelAmrap => 'AMRAP';

  @override
  String get timerLabelForTime => 'For Time';

  @override
  String get timerLabelInterval => 'Interval';
}
