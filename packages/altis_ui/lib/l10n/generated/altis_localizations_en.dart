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

  @override
  String get actionDismiss => 'Dismiss';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionArchive => 'Archive';

  @override
  String get actionRefresh => 'Refresh';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionPreview => 'Preview';

  @override
  String get actionClose => 'Close';

  @override
  String get categoryStrengthHypertrophy => 'Strength & Hypertrophy';

  @override
  String get categoryConditioningHiit => 'Conditioning / HIIT';

  @override
  String get categorySportSkill => 'Sport & Skill';

  @override
  String get categoryMobilityRecovery => 'Mobility & Recovery';

  @override
  String get categoryPeriodizedHybrid => 'Periodized Hybrid';

  @override
  String get categoryStrengthShort => 'Strength';

  @override
  String get categoryConditioningShort => 'HIIT';

  @override
  String get categorySportSkillShort => 'Skill';

  @override
  String get categoryMobilityShort => 'Mobility';

  @override
  String get categoryHybridShort => 'Hybrid';

  @override
  String get blockTypeStraightSets => 'Straight Sets';

  @override
  String get blockTypeSuperset => 'Superset';

  @override
  String get blockTypeCircuit => 'Circuit';

  @override
  String get blockTypeEmom => 'EMOM';

  @override
  String get blockTypeAmrap => 'AMRAP';

  @override
  String get blockTypeForTime => 'For Time';

  @override
  String get blockTypeInterval => 'Interval';

  @override
  String get blockTypeSkillDrill => 'Skill Drill';

  @override
  String get blockTypeMobilityFlow => 'Mobility Flow';

  @override
  String get blockTypeBenchmarkTest => 'Benchmark Test';

  @override
  String get prescriptionLoadReps => 'Load & Reps';

  @override
  String get prescriptionPct1Rm => '%1RM';

  @override
  String get prescriptionRpeRir => 'RPE / RIR';

  @override
  String get prescriptionTimeInterval => 'Time Interval';

  @override
  String get prescriptionDistancePace => 'Distance / Pace';

  @override
  String get prescriptionHoldBreath => 'Hold & Breath';

  @override
  String get prescriptionDrillQuality => 'Drill Quality';

  @override
  String get coachNavRoster => 'Roster';

  @override
  String get coachNavExercises => 'Exercises';

  @override
  String get coachNavPrograms => 'Programs';

  @override
  String get coachNavWeekBuilder => 'Week Builder';

  @override
  String get coachStudioSubtitle => 'Multi-Category Polymorphic Programming';

  @override
  String get coachReadOnlyScopeNotice =>
      'Group Coach view: you can edit drafts and Training Groups assigned to you.';

  @override
  String get roleClubOwner => 'Club Owner';

  @override
  String get roleHeadCoach => 'Head Coach';

  @override
  String get roleGroupCoach => 'Group Coach';

  @override
  String get roleAthlete => 'Athlete';

  @override
  String get rosterTitle => 'Club & Group Roster';

  @override
  String get rosterTrainingGroupsHeading => 'Training Groups';

  @override
  String get rosterAthletesHeading => 'Athletes';

  @override
  String get rosterCreateGroupAction => 'New Training Group';

  @override
  String get rosterArchiveGroupAction => 'Archive Group';

  @override
  String get rosterArchivedBadge => 'Archived';

  @override
  String get rosterInviteMemberAction => 'Invite Member';

  @override
  String get rosterInviteEmailLabel => 'Email address';

  @override
  String get rosterInviteRoleLabel => 'Club role';

  @override
  String get rosterInviteSendAction => 'Send Invite';

  @override
  String get rosterGroupNameLabel => 'Training Group name';

  @override
  String get rosterDisciplineTagLabel => 'Discipline tag';

  @override
  String get rosterScalingTierLabel => 'Scaling Tier';

  @override
  String rosterMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
      zero: 'No members',
    );
    return '$_temp0';
  }

  @override
  String rosterGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Training Groups',
      one: '1 Training Group',
      zero: 'No Training Groups',
    );
    return '$_temp0';
  }

  @override
  String get rosterEmptyGroups =>
      'Create a Training Group to organize athletes and assign programs.';

  @override
  String get exerciseLibraryTitle => 'Exercise Library';

  @override
  String get exerciseSearchHint => 'Search exercises, patterns, or equipment';

  @override
  String get exerciseCreateAction => 'New Exercise';

  @override
  String get exerciseGlobalSeedBadge => 'Global Seed';

  @override
  String get exerciseClubOwnedBadge => 'Club Exercise';

  @override
  String get exerciseGlobalReadOnlyHint =>
      'Global seed exercises are read-only across all Clubs.';

  @override
  String get exerciseNameLabel => 'Exercise name';

  @override
  String get exerciseMovementPatternLabel => 'Movement pattern';

  @override
  String get exerciseEquipmentLabel => 'Equipment';

  @override
  String get exerciseCuesLabel => 'Coaching cues';

  @override
  String get exerciseRecoveryMovementLabel => 'Mobility / recovery movement';

  @override
  String get exerciseEmptySearch => 'No exercises match your current search.';

  @override
  String get programsTitle => 'Programs';

  @override
  String get programCreateAction => 'New Program';

  @override
  String get programTitleLabel => 'Program title';

  @override
  String get programCategoryLabel => 'Program Category';

  @override
  String get programDescriptionLabel => 'Description';

  @override
  String get programStatusDraft => 'Draft';

  @override
  String get programStatusPublished => 'Published';

  @override
  String get programStatusArchived => 'Archived';

  @override
  String programVersionLabel(int version) {
    return 'v$version';
  }

  @override
  String weekBuilderTitle(int weekNumber) {
    return 'Week $weekNumber';
  }

  @override
  String weekPhaseLabel(String phase) {
    return 'Phase: $phase';
  }

  @override
  String weekDeloadLabel(int percent) {
    return 'Deload $percent%';
  }

  @override
  String get weekDayShortMon => 'Mon';

  @override
  String get weekDayShortTue => 'Tue';

  @override
  String get weekDayShortWed => 'Wed';

  @override
  String get weekDayShortThu => 'Thu';

  @override
  String get weekDayShortFri => 'Fri';

  @override
  String get weekDayShortSat => 'Sat';

  @override
  String get weekDayShortSun => 'Sun';

  @override
  String get builderAddBlockAction => 'Add Block';

  @override
  String get builderAddWorkoutDayAction => 'Add Workout';

  @override
  String get builderQuickPresetsHeading => 'Quick Presets';

  @override
  String get builderScalingPreviewHeading => 'Tier Preview';

  @override
  String get builderScalingVariantsHeading => 'Scaling Variants';

  @override
  String get builderPrescriptionHeading => 'Prescription';

  @override
  String builderBlockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count blocks',
      one: '1 block',
      zero: 'No blocks',
    );
    return '$_temp0';
  }

  @override
  String get builderEmptyDay => 'No Workout Blocks scheduled for this day.';

  @override
  String get builderSaveChangesAction => 'Save Changes';

  @override
  String get builderUnsavedChangesNotice =>
      'You have unsaved edits in this Program Week.';

  @override
  String get publishWeekAction => 'Publish Week';

  @override
  String get publishDialogTitle => 'Publish Program Week';

  @override
  String get publishSelectGroupsLabel => 'Select Training Groups';

  @override
  String get publishStartsOnLabel => 'Starts on';

  @override
  String get publishEndsOnLabel => 'Ends on (optional)';

  @override
  String get publishConfirmNonMedicalLabel =>
      'I confirm this track provides general athletic mobility & recovery coaching only (non-medical).';

  @override
  String get publishSuccessTitle => 'Week Published';

  @override
  String publishSummaryTemplates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Workout Templates',
      one: '1 Workout Template',
    );
    return '$_temp0';
  }

  @override
  String publishSummaryGroups(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Training Groups',
      one: '1 Training Group',
    );
    return '$_temp0';
  }

  @override
  String publishSuccessMessage(String templates, String groups, int version) {
    return 'Published $templates to $groups (v$version).';
  }

  @override
  String get publishConflictTitle => 'Version Conflict';

  @override
  String get publishConflictMessage =>
      'Another coach updated this program since you opened it. Refresh to load the latest version before retrying.';

  @override
  String get publishPermissionDeniedTitle => 'Permission Required';

  @override
  String get publishPermissionDeniedMessage =>
      'Your Club role does not allow publishing to the selected Training Groups.';

  @override
  String get publishValidationErrorTitle => 'Cannot Publish Week';

  @override
  String get publishValidationErrorMessage =>
      'Select at least one active Training Group and ensure every Workout Block is valid.';

  @override
  String get publishRefreshAndRetryAction => 'Refresh & Retry';

  @override
  String get coachSignInRequiredNotice =>
      'Sign in with an active Club session to load and edit Coach Studio data.';

  @override
  String get coachReadOnlyProgramNotice =>
      'Read-only view: your Club role cannot edit this Program.';

  @override
  String get rosterSelectGroupPrompt =>
      'Select a Training Group to view and manage its roster.';

  @override
  String get rosterNoMembersInGroup =>
      'No members assigned to this Training Group yet.';

  @override
  String get rosterUnarchiveGroupAction => 'Restore Group';

  @override
  String rosterInviteSuccess(String email) {
    return 'Invite sent to $email.';
  }

  @override
  String get builderNoProgramSelected =>
      'Select a Program to open the Weekly Block Builder.';

  @override
  String get builderAddWeekAction => 'Add Week';

  @override
  String get builderAddItemAction => 'Add Exercise';

  @override
  String get builderWorkoutTitleLabel => 'Workout title';

  @override
  String get builderEstimatedMinutesLabel => 'Estimated minutes';

  @override
  String get builderCoachBriefLabel => 'Coach brief';

  @override
  String get builderScaledBadge => 'Scaled';

  @override
  String get builderBenchmarkRequired => 'Requires 1RM benchmark';

  @override
  String builderSampleBenchmarkLabel(String unit) {
    return 'Preview 1RM ($unit)';
  }

  @override
  String get authSignInTitle => 'Sign In to ALTIS';

  @override
  String get authSignInAction => 'Sign In';

  @override
  String get authSignOutAction => 'Sign Out';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get programsEmpty =>
      'Create your first Program across Strength, HIIT, Skill, Mobility, or Hybrid tracks.';

  @override
  String get filterAll => 'All';
}
