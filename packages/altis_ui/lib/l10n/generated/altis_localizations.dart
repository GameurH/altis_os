import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'altis_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AltisLocalizations
/// returned by `AltisLocalizations.of(context)`.
///
/// Applications need to include `AltisLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/altis_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AltisLocalizations.localizationsDelegates,
///   supportedLocales: AltisLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AltisLocalizations.supportedLocales
/// property.
abstract class AltisLocalizations {
  AltisLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AltisLocalizations? of(BuildContext context) {
    return Localizations.of<AltisLocalizations>(context, AltisLocalizations);
  }

  static const LocalizationsDelegate<AltisLocalizations> delegate =
      _AltisLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitleAthlete.
  ///
  /// In en, this message translates to:
  /// **'ALTIS Athlete'**
  String get appTitleAthlete;

  /// No description provided for @appTitleCoach.
  ///
  /// In en, this message translates to:
  /// **'ALTIS Coach Studio'**
  String get appTitleCoach;

  /// No description provided for @athleteGymFloorTitle.
  ///
  /// In en, this message translates to:
  /// **'ALTIS Athlete — Gym Floor'**
  String get athleteGymFloorTitle;

  /// No description provided for @nonMedicalDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'General athletic mobility & recovery coaching only—not medical advice or clinical rehabilitation. Stop and consult a licensed clinician if you experience sharp or persistent pain.'**
  String get nonMedicalDisclaimer;

  /// Count of offline Set Logs waiting in sync_outbox.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set queued offline} other{{count} sets queued offline}}'**
  String syncStatusOfflineQueued(int count);

  /// No description provided for @tierRx.
  ///
  /// In en, this message translates to:
  /// **'RX'**
  String get tierRx;

  /// No description provided for @tierPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get tierPerformance;

  /// No description provided for @tierFoundations.
  ///
  /// In en, this message translates to:
  /// **'Foundations'**
  String get tierFoundations;

  /// Accessibility tooltip for decrementing a metric stepper.
  ///
  /// In en, this message translates to:
  /// **'Decrease {label}'**
  String metricDecrease(String label);

  /// Accessibility tooltip for incrementing a metric stepper.
  ///
  /// In en, this message translates to:
  /// **'Increase {label}'**
  String metricIncrease(String label);

  /// No description provided for @actionLogSet.
  ///
  /// In en, this message translates to:
  /// **'Log Set'**
  String get actionLogSet;

  /// No description provided for @actionCompleteBlock.
  ///
  /// In en, this message translates to:
  /// **'Complete Block'**
  String get actionCompleteBlock;

  /// Formatted count of sets in a Workout Block.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set} other{{count} sets}}'**
  String setCountLabel(int count);

  /// Formatted count of rounds in an EMOM, AMRAP, or interval block.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 round} other{{count} rounds}}'**
  String roundCountLabel(int count);

  /// No description provided for @timerLabelRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get timerLabelRest;

  /// No description provided for @timerLabelEmom.
  ///
  /// In en, this message translates to:
  /// **'EMOM'**
  String get timerLabelEmom;

  /// No description provided for @timerLabelAmrap.
  ///
  /// In en, this message translates to:
  /// **'AMRAP'**
  String get timerLabelAmrap;

  /// No description provided for @timerLabelForTime.
  ///
  /// In en, this message translates to:
  /// **'For Time'**
  String get timerLabelForTime;

  /// No description provided for @timerLabelInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get timerLabelInterval;
}

class _AltisLocalizationsDelegate
    extends LocalizationsDelegate<AltisLocalizations> {
  const _AltisLocalizationsDelegate();

  @override
  Future<AltisLocalizations> load(Locale locale) {
    return SynchronousFuture<AltisLocalizations>(
      lookupAltisLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AltisLocalizationsDelegate old) => false;
}

AltisLocalizations lookupAltisLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AltisLocalizationsEn();
  }

  throw FlutterError(
    'AltisLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
