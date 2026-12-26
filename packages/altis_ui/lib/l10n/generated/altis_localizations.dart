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

  /// No description provided for @actionDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get actionDismiss;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get actionCreate;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get actionArchive;

  /// No description provided for @actionRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get actionRefresh;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get actionPreview;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @categoryStrengthHypertrophy.
  ///
  /// In en, this message translates to:
  /// **'Strength & Hypertrophy'**
  String get categoryStrengthHypertrophy;

  /// No description provided for @categoryConditioningHiit.
  ///
  /// In en, this message translates to:
  /// **'Conditioning / HIIT'**
  String get categoryConditioningHiit;

  /// No description provided for @categorySportSkill.
  ///
  /// In en, this message translates to:
  /// **'Sport & Skill'**
  String get categorySportSkill;

  /// No description provided for @categoryMobilityRecovery.
  ///
  /// In en, this message translates to:
  /// **'Mobility & Recovery'**
  String get categoryMobilityRecovery;

  /// No description provided for @categoryPeriodizedHybrid.
  ///
  /// In en, this message translates to:
  /// **'Periodized Hybrid'**
  String get categoryPeriodizedHybrid;

  /// No description provided for @categoryStrengthShort.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get categoryStrengthShort;

  /// No description provided for @categoryConditioningShort.
  ///
  /// In en, this message translates to:
  /// **'HIIT'**
  String get categoryConditioningShort;

  /// No description provided for @categorySportSkillShort.
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get categorySportSkillShort;

  /// No description provided for @categoryMobilityShort.
  ///
  /// In en, this message translates to:
  /// **'Mobility'**
  String get categoryMobilityShort;

  /// No description provided for @categoryHybridShort.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get categoryHybridShort;

  /// No description provided for @blockTypeStraightSets.
  ///
  /// In en, this message translates to:
  /// **'Straight Sets'**
  String get blockTypeStraightSets;

  /// No description provided for @blockTypeSuperset.
  ///
  /// In en, this message translates to:
  /// **'Superset'**
  String get blockTypeSuperset;

  /// No description provided for @blockTypeCircuit.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get blockTypeCircuit;

  /// No description provided for @blockTypeEmom.
  ///
  /// In en, this message translates to:
  /// **'EMOM'**
  String get blockTypeEmom;

  /// No description provided for @blockTypeAmrap.
  ///
  /// In en, this message translates to:
  /// **'AMRAP'**
  String get blockTypeAmrap;

  /// No description provided for @blockTypeForTime.
  ///
  /// In en, this message translates to:
  /// **'For Time'**
  String get blockTypeForTime;

  /// No description provided for @blockTypeInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get blockTypeInterval;

  /// No description provided for @blockTypeSkillDrill.
  ///
  /// In en, this message translates to:
  /// **'Skill Drill'**
  String get blockTypeSkillDrill;

  /// No description provided for @blockTypeMobilityFlow.
  ///
  /// In en, this message translates to:
  /// **'Mobility Flow'**
  String get blockTypeMobilityFlow;

  /// No description provided for @blockTypeBenchmarkTest.
  ///
  /// In en, this message translates to:
  /// **'Benchmark Test'**
  String get blockTypeBenchmarkTest;

  /// No description provided for @prescriptionLoadReps.
  ///
  /// In en, this message translates to:
  /// **'Load & Reps'**
  String get prescriptionLoadReps;

  /// No description provided for @prescriptionPct1Rm.
  ///
  /// In en, this message translates to:
  /// **'%1RM'**
  String get prescriptionPct1Rm;

  /// No description provided for @prescriptionRpeRir.
  ///
  /// In en, this message translates to:
  /// **'RPE / RIR'**
  String get prescriptionRpeRir;

  /// No description provided for @prescriptionTimeInterval.
  ///
  /// In en, this message translates to:
  /// **'Time Interval'**
  String get prescriptionTimeInterval;

  /// No description provided for @prescriptionDistancePace.
  ///
  /// In en, this message translates to:
  /// **'Distance / Pace'**
  String get prescriptionDistancePace;

  /// No description provided for @prescriptionHoldBreath.
  ///
  /// In en, this message translates to:
  /// **'Hold & Breath'**
  String get prescriptionHoldBreath;

  /// No description provided for @prescriptionDrillQuality.
  ///
  /// In en, this message translates to:
  /// **'Drill Quality'**
  String get prescriptionDrillQuality;

  /// No description provided for @coachNavRoster.
  ///
  /// In en, this message translates to:
  /// **'Roster'**
  String get coachNavRoster;

  /// No description provided for @coachNavExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get coachNavExercises;

  /// No description provided for @coachNavPrograms.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get coachNavPrograms;

  /// No description provided for @coachNavWeekBuilder.
  ///
  /// In en, this message translates to:
  /// **'Week Builder'**
  String get coachNavWeekBuilder;

  /// No description provided for @coachStudioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-Category Polymorphic Programming'**
  String get coachStudioSubtitle;

  /// No description provided for @coachReadOnlyScopeNotice.
  ///
  /// In en, this message translates to:
  /// **'Group Coach view: you can edit drafts and Training Groups assigned to you.'**
  String get coachReadOnlyScopeNotice;

  /// No description provided for @roleClubOwner.
  ///
  /// In en, this message translates to:
  /// **'Club Owner'**
  String get roleClubOwner;

  /// No description provided for @roleHeadCoach.
  ///
  /// In en, this message translates to:
  /// **'Head Coach'**
  String get roleHeadCoach;

  /// No description provided for @roleGroupCoach.
  ///
  /// In en, this message translates to:
  /// **'Group Coach'**
  String get roleGroupCoach;

  /// No description provided for @roleAthlete.
  ///
  /// In en, this message translates to:
  /// **'Athlete'**
  String get roleAthlete;

  /// No description provided for @rosterTitle.
  ///
  /// In en, this message translates to:
  /// **'Club & Group Roster'**
  String get rosterTitle;

  /// No description provided for @rosterTrainingGroupsHeading.
  ///
  /// In en, this message translates to:
  /// **'Training Groups'**
  String get rosterTrainingGroupsHeading;

  /// No description provided for @rosterAthletesHeading.
  ///
  /// In en, this message translates to:
  /// **'Athletes'**
  String get rosterAthletesHeading;

  /// No description provided for @rosterCreateGroupAction.
  ///
  /// In en, this message translates to:
  /// **'New Training Group'**
  String get rosterCreateGroupAction;

  /// No description provided for @rosterArchiveGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Archive Group'**
  String get rosterArchiveGroupAction;

  /// No description provided for @rosterArchivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get rosterArchivedBadge;

  /// No description provided for @rosterInviteMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Invite Member'**
  String get rosterInviteMemberAction;

  /// No description provided for @rosterInviteEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get rosterInviteEmailLabel;

  /// No description provided for @rosterInviteRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Club role'**
  String get rosterInviteRoleLabel;

  /// No description provided for @rosterInviteSendAction.
  ///
  /// In en, this message translates to:
  /// **'Send Invite'**
  String get rosterInviteSendAction;

  /// No description provided for @rosterGroupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Training Group name'**
  String get rosterGroupNameLabel;

  /// No description provided for @rosterDisciplineTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Discipline tag'**
  String get rosterDisciplineTagLabel;

  /// No description provided for @rosterScalingTierLabel.
  ///
  /// In en, this message translates to:
  /// **'Scaling Tier'**
  String get rosterScalingTierLabel;

  /// Count of members in a Training Group or Club.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No members} =1{1 member} other{{count} members}}'**
  String rosterMemberCount(int count);

  /// Count of Training Groups in a Club.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No Training Groups} =1{1 Training Group} other{{count} Training Groups}}'**
  String rosterGroupCount(int count);

  /// No description provided for @rosterEmptyGroups.
  ///
  /// In en, this message translates to:
  /// **'Create a Training Group to organize athletes and assign programs.'**
  String get rosterEmptyGroups;

  /// No description provided for @exerciseLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercise Library'**
  String get exerciseLibraryTitle;

  /// No description provided for @exerciseSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercises, patterns, or equipment'**
  String get exerciseSearchHint;

  /// No description provided for @exerciseCreateAction.
  ///
  /// In en, this message translates to:
  /// **'New Exercise'**
  String get exerciseCreateAction;

  /// No description provided for @exerciseGlobalSeedBadge.
  ///
  /// In en, this message translates to:
  /// **'Global Seed'**
  String get exerciseGlobalSeedBadge;

  /// No description provided for @exerciseClubOwnedBadge.
  ///
  /// In en, this message translates to:
  /// **'Club Exercise'**
  String get exerciseClubOwnedBadge;

  /// No description provided for @exerciseGlobalReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Global seed exercises are read-only across all Clubs.'**
  String get exerciseGlobalReadOnlyHint;

  /// No description provided for @exerciseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get exerciseNameLabel;

  /// No description provided for @exerciseMovementPatternLabel.
  ///
  /// In en, this message translates to:
  /// **'Movement pattern'**
  String get exerciseMovementPatternLabel;

  /// No description provided for @exerciseEquipmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get exerciseEquipmentLabel;

  /// No description provided for @exerciseCuesLabel.
  ///
  /// In en, this message translates to:
  /// **'Coaching cues'**
  String get exerciseCuesLabel;

  /// No description provided for @exerciseRecoveryMovementLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobility / recovery movement'**
  String get exerciseRecoveryMovementLabel;

  /// No description provided for @exerciseEmptySearch.
  ///
  /// In en, this message translates to:
  /// **'No exercises match your current search.'**
  String get exerciseEmptySearch;

  /// No description provided for @programsTitle.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get programsTitle;

  /// No description provided for @programCreateAction.
  ///
  /// In en, this message translates to:
  /// **'New Program'**
  String get programCreateAction;

  /// No description provided for @programTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Program title'**
  String get programTitleLabel;

  /// No description provided for @programCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Program Category'**
  String get programCategoryLabel;

  /// No description provided for @programDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get programDescriptionLabel;

  /// No description provided for @programStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get programStatusDraft;

  /// No description provided for @programStatusPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get programStatusPublished;

  /// No description provided for @programStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get programStatusArchived;

  /// Short version badge for a program.
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String programVersionLabel(int version);

  /// Header title for a Program Week in Coach Studio.
  ///
  /// In en, this message translates to:
  /// **'Week {weekNumber}'**
  String weekBuilderTitle(int weekNumber);

  /// Training phase label for a Program Week.
  ///
  /// In en, this message translates to:
  /// **'Phase: {phase}'**
  String weekPhaseLabel(String phase);

  /// Deload percentage badge for a Program Week.
  ///
  /// In en, this message translates to:
  /// **'Deload {percent}%'**
  String weekDeloadLabel(int percent);

  /// No description provided for @weekDayShortMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekDayShortMon;

  /// No description provided for @weekDayShortTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekDayShortTue;

  /// No description provided for @weekDayShortWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekDayShortWed;

  /// No description provided for @weekDayShortThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekDayShortThu;

  /// No description provided for @weekDayShortFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekDayShortFri;

  /// No description provided for @weekDayShortSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekDayShortSat;

  /// No description provided for @weekDayShortSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekDayShortSun;

  /// No description provided for @builderAddBlockAction.
  ///
  /// In en, this message translates to:
  /// **'Add Block'**
  String get builderAddBlockAction;

  /// No description provided for @builderAddWorkoutDayAction.
  ///
  /// In en, this message translates to:
  /// **'Add Workout'**
  String get builderAddWorkoutDayAction;

  /// No description provided for @builderQuickPresetsHeading.
  ///
  /// In en, this message translates to:
  /// **'Quick Presets'**
  String get builderQuickPresetsHeading;

  /// No description provided for @builderScalingPreviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Tier Preview'**
  String get builderScalingPreviewHeading;

  /// No description provided for @builderScalingVariantsHeading.
  ///
  /// In en, this message translates to:
  /// **'Scaling Variants'**
  String get builderScalingVariantsHeading;

  /// No description provided for @builderPrescriptionHeading.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get builderPrescriptionHeading;

  /// Count of Workout Blocks in a Workout Template.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No blocks} =1{1 block} other{{count} blocks}}'**
  String builderBlockCount(int count);

  /// No description provided for @builderEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'No Workout Blocks scheduled for this day.'**
  String get builderEmptyDay;

  /// No description provided for @builderSaveChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get builderSaveChangesAction;

  /// No description provided for @builderUnsavedChangesNotice.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved edits in this Program Week.'**
  String get builderUnsavedChangesNotice;

  /// No description provided for @publishWeekAction.
  ///
  /// In en, this message translates to:
  /// **'Publish Week'**
  String get publishWeekAction;

  /// No description provided for @publishDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish Program Week'**
  String get publishDialogTitle;

  /// No description provided for @publishSelectGroupsLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Training Groups'**
  String get publishSelectGroupsLabel;

  /// No description provided for @publishStartsOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get publishStartsOnLabel;

  /// No description provided for @publishEndsOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends on (optional)'**
  String get publishEndsOnLabel;

  /// No description provided for @publishConfirmNonMedicalLabel.
  ///
  /// In en, this message translates to:
  /// **'I confirm this track provides general athletic mobility & recovery coaching only (non-medical).'**
  String get publishConfirmNonMedicalLabel;

  /// No description provided for @publishSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Week Published'**
  String get publishSuccessTitle;

  /// Count of Workout Templates published in a week.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Workout Template} other{{count} Workout Templates}}'**
  String publishSummaryTemplates(int count);

  /// Count of Training Groups targeted by a publish action.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Training Group} other{{count} Training Groups}}'**
  String publishSummaryGroups(int count);

  /// Summary banner message shown after publishing a Program Week.
  ///
  /// In en, this message translates to:
  /// **'Published {templates} to {groups} (v{version}).'**
  String publishSuccessMessage(String templates, String groups, int version);

  /// No description provided for @publishConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Version Conflict'**
  String get publishConflictTitle;

  /// No description provided for @publishConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'Another coach updated this program since you opened it. Refresh to load the latest version before retrying.'**
  String get publishConflictMessage;

  /// No description provided for @publishPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission Required'**
  String get publishPermissionDeniedTitle;

  /// No description provided for @publishPermissionDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Club role does not allow publishing to the selected Training Groups.'**
  String get publishPermissionDeniedMessage;

  /// No description provided for @publishValidationErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot Publish Week'**
  String get publishValidationErrorTitle;

  /// No description provided for @publishValidationErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Select at least one active Training Group and ensure every Workout Block is valid.'**
  String get publishValidationErrorMessage;

  /// No description provided for @publishRefreshAndRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh & Retry'**
  String get publishRefreshAndRetryAction;

  /// No description provided for @coachSignInRequiredNotice.
  ///
  /// In en, this message translates to:
  /// **'Sign in with an active Club session to load and edit Coach Studio data.'**
  String get coachSignInRequiredNotice;

  /// No description provided for @coachReadOnlyProgramNotice.
  ///
  /// In en, this message translates to:
  /// **'Read-only view: your Club role cannot edit this Program.'**
  String get coachReadOnlyProgramNotice;

  /// No description provided for @rosterSelectGroupPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a Training Group to view and manage its roster.'**
  String get rosterSelectGroupPrompt;

  /// No description provided for @rosterNoMembersInGroup.
  ///
  /// In en, this message translates to:
  /// **'No members assigned to this Training Group yet.'**
  String get rosterNoMembersInGroup;

  /// No description provided for @rosterUnarchiveGroupAction.
  ///
  /// In en, this message translates to:
  /// **'Restore Group'**
  String get rosterUnarchiveGroupAction;

  /// Confirmation banner shown after sending a Club invite.
  ///
  /// In en, this message translates to:
  /// **'Invite sent to {email}.'**
  String rosterInviteSuccess(String email);

  /// No description provided for @builderNoProgramSelected.
  ///
  /// In en, this message translates to:
  /// **'Select a Program to open the Weekly Block Builder.'**
  String get builderNoProgramSelected;

  /// No description provided for @builderAddWeekAction.
  ///
  /// In en, this message translates to:
  /// **'Add Week'**
  String get builderAddWeekAction;

  /// No description provided for @builderAddItemAction.
  ///
  /// In en, this message translates to:
  /// **'Add Exercise'**
  String get builderAddItemAction;

  /// No description provided for @builderWorkoutTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Workout title'**
  String get builderWorkoutTitleLabel;

  /// No description provided for @builderEstimatedMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated minutes'**
  String get builderEstimatedMinutesLabel;

  /// No description provided for @builderCoachBriefLabel.
  ///
  /// In en, this message translates to:
  /// **'Coach brief'**
  String get builderCoachBriefLabel;

  /// No description provided for @builderScaledBadge.
  ///
  /// In en, this message translates to:
  /// **'Scaled'**
  String get builderScaledBadge;

  /// No description provided for @builderBenchmarkRequired.
  ///
  /// In en, this message translates to:
  /// **'Requires 1RM benchmark'**
  String get builderBenchmarkRequired;

  /// Label for sample 1RM benchmark input in the live tier preview panel.
  ///
  /// In en, this message translates to:
  /// **'Preview 1RM ({unit})'**
  String builderSampleBenchmarkLabel(String unit);

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In to ALTIS'**
  String get authSignInTitle;

  /// No description provided for @authSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInAction;

  /// No description provided for @authSignOutAction.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOutAction;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @programsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create your first Program across Strength, HIIT, Skill, Mobility, or Hybrid tracks.'**
  String get programsEmpty;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;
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
