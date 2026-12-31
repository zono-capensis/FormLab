// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FormLab';

  @override
  String get navToday => 'Today';

  @override
  String get navWorkout => 'Workout';

  @override
  String get navMobility => 'Mobility';

  @override
  String get navProgress => 'Progress';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get commonClose => 'Close';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRename => 'Rename';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonAll => 'All';

  @override
  String get commonAllFem => 'All';

  @override
  String get commonView => 'View';

  @override
  String get commonOffline => 'Offline';

  @override
  String get commonCopyLink => 'Copy link';

  @override
  String get commonLinkCopied => 'Link copied to clipboard';

  @override
  String commonDaysCount(int count) {
    return '$count days';
  }

  @override
  String commonMinCount(int count) {
    return '$count min';
  }

  @override
  String commonApproxMin(int count) {
    return '~$count min';
  }

  @override
  String commonSetsCount(int count) {
    return '$count sets';
  }

  @override
  String commonExercisesCount(int count) {
    return '$count exercises';
  }

  @override
  String commonStepsCount(int count) {
    return '$count steps';
  }

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeTitle => 'App theme';

  @override
  String get settingsThemeSubtitle =>
      'Defaults to System and persists locally on this device.';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsLanguageTitle => 'App language';

  @override
  String get settingsLanguageSubtitle =>
      'Changes immediately and persists locally on this device.';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsAiSection => 'Artificial Intelligence (BYOK)';

  @override
  String get settingsGeminiKeyTitle => 'Gemini API Key';

  @override
  String get settingsGeminiKeyConfigured => 'Configured';

  @override
  String get settingsGeminiKeyOfflineMode => 'Offline mode';

  @override
  String get settingsGeminiKeyDesc =>
      'Optional (Bring Your Own Key). Stored only on your device for \"Ask AI Coach\". Without a key, FormLab runs 100% offline.';

  @override
  String get settingsGeminiKeyLabel => 'Your Google AI Studio API Key';

  @override
  String get settingsGeminiShowKey => 'Show key';

  @override
  String get settingsGeminiHideKey => 'Hide key';

  @override
  String get settingsGeminiSaveKey => 'Save key';

  @override
  String get settingsGeminiKeySavedMsg =>
      'Gemini API Key saved locally on this device.';

  @override
  String get settingsGeminiKeyClearedMsg =>
      'API Key removed. AI Coach will run in offline mode.';

  @override
  String get settingsMobilityReminderSection => 'Mobility reminder';

  @override
  String get settingsMobilityReminderTitle => 'Daily postural break';

  @override
  String settingsMobilityReminderActive(String time) {
    return 'Active preference: $time';
  }

  @override
  String settingsMobilityReminderInactive(String time) {
    return 'Off · suggested time $time';
  }

  @override
  String get settingsEcosystemSection => 'Ecosystem (Macrolab & ChefLab)';

  @override
  String get settingsHealthConnectTitle => 'Health Connect readiness';

  @override
  String get settingsHealthConnectOn =>
      'Enabled · reads Sleep, RHR & HRV (opt-in permissions)';

  @override
  String get settingsHealthConnectOff =>
      'Enable to read Sleep, RHR & HRV from Android Health Connect';

  @override
  String get settingsMacrolabDesc =>
      'Export date, duration, volume, calories and readiness as JSON.';

  @override
  String get settingsMacrolabExportBtn => 'Export today\'s summary (JSON)';

  @override
  String get settingsMacrolabDialogTitle => 'Today\'s summary (Macrolab)';

  @override
  String get settingsMacrolabDialogDesc =>
      'Structured JSON ready to import or share with Macrolab:';

  @override
  String get settingsMacrolabCopyJson => 'Copy JSON';

  @override
  String get settingsMacrolabCopiedMsg =>
      'Today\'s JSON summary copied to clipboard.';

  @override
  String get settingsChefLabDesc =>
      'Post-workout Deep Link (cheflab://recipes) with fallback prompt copy.';

  @override
  String get settingsChefLabBtn => 'Find post-workout meal in ChefLab';

  @override
  String get settingsStorageSection => 'Local storage';

  @override
  String get settingsStorageTitle => 'Offline-First SQLite';

  @override
  String settingsStorageSubtitle(String dbName, int version) {
    return 'Database $dbName · schema v$version (preferences, check-ins, exercises, routines, sessions, cardio & mobility)';
  }

  @override
  String chefLabNotInstalled(String prompt) {
    return 'ChefLab is not installed. Suggested prompt: \"$prompt\"';
  }

  @override
  String get chefLabCopyPrompt => 'Copy prompt';

  @override
  String get chefLabPromptCopied => 'Post-workout prompt copied to clipboard.';

  @override
  String chefLabFallbackPromptTemplate(int kcal) {
    return 'High-protein post-workout recipe (~$kcal kcal burned)';
  }

  @override
  String get todayEyebrow => 'DAILY DASHBOARD';

  @override
  String get todayHeadline => 'Recovery and today\'s focus';

  @override
  String get todayQuickActionsHeader => 'Today\'s quick actions';

  @override
  String get todayCardioRecommendedTitle => 'Light cardio recommended';

  @override
  String get todayCardioRecommendedDesc =>
      'Low readiness: prioritize Zone 2 treadmill walking and recovery.';

  @override
  String get todayCardioRecommendedBtn => 'Log light cardio';

  @override
  String get todayConfigureRoutineTitle => 'Set up your workout routine';

  @override
  String get todayConfigureRoutineDesc =>
      'Generate your first offline plan in under 30 seconds.';

  @override
  String todayRoutineSummary(int exercises, int minutes) {
    return '$exercises exercises · ~$minutes min';
  }

  @override
  String get todayStartSessionBtn => 'Start today\'s session';

  @override
  String get todayGenerateOfflineBtn => 'Generate offline routine';

  @override
  String todayMobilitySummary(int minutes, int steps) {
    return 'Recommended micro-routine · $minutes min · $steps steps';
  }

  @override
  String get todayStartMobilityBtn => 'Start postural break';

  @override
  String get todayChefLabTitle => 'Post-workout nutrition (ChefLab)';

  @override
  String todayChefLabDescActive(int kcal) {
    return 'Estimated $kcal active kcal today · find high-protein recipes.';
  }

  @override
  String get todayChefLabDescDefault =>
      'Find high-protein meal ideas right after finishing your session.';

  @override
  String get readinessTitle => 'Readiness Traffic Light';

  @override
  String get readinessPending => 'Not logged';

  @override
  String get readinessOptimalLabel => 'Ready to push';

  @override
  String get readinessModerateLabel => 'Maintenance mode';

  @override
  String get readinessLowLabel => 'Deload / Recovery';

  @override
  String get readinessLightOptimal => 'Optimal';

  @override
  String get readinessLightOptimalSub => '75–100 · Push';

  @override
  String get readinessLightModerate => 'Moderate';

  @override
  String get readinessLightModerateSub => '50–74 · Maintain';

  @override
  String get readinessLightLow => 'Deload';

  @override
  String get readinessLightLowSub => '<50 · Recover';

  @override
  String get readinessPendingDesc =>
      'Complete your morning check-in to calculate your recovery score and adapt training volume and intensity.';

  @override
  String get readinessOptimalRec =>
      'Your recovery is in the optimal zone. Aim for progressive overload (+2.5% weight or +1 rep) in today\'s routine.';

  @override
  String get readinessModerateRec =>
      'Moderate recovery. Keep your working weights with clean form or drop 1 set on high-fatigue compounds.';

  @override
  String get readinessLowRec =>
      'Accumulated fatigue or low sleep. Prioritize light Zone 2 treadmill cardio and a postural mobility micro-routine.';

  @override
  String get checkinTitle => 'Morning check-in';

  @override
  String get checkinStatusCompleted => 'Completed';

  @override
  String get checkinStatusPending => 'Pending';

  @override
  String checkinCompletedDesc(String quality) {
    return 'Today\'s check-in saved ($quality★ sleep quality). You can update it anytime.';
  }

  @override
  String get checkinPendingDesc =>
      'Log sleep hours, quality, energy and stress in 10 seconds to calculate your readiness.';

  @override
  String get checkinMetricSleep => 'Sleep';

  @override
  String get checkinMetricEnergy => 'Energy';

  @override
  String get checkinMetricStress => 'Stress';

  @override
  String get checkinUpdateBtn => 'Update today\'s check-in';

  @override
  String get checkinStartBtn => 'Log daily check-in';

  @override
  String get checkinSleepHoursLabel => 'Sleep hours';

  @override
  String get checkinSleepQualityLabel => 'Sleep quality';

  @override
  String get checkinSleepQualityLow => 'Poor';

  @override
  String get checkinSleepQualityHigh => 'Excellent';

  @override
  String get checkinEnergyLabel => 'Energy level';

  @override
  String get checkinEnergyLow => 'Low';

  @override
  String get checkinEnergyHigh => 'High';

  @override
  String get checkinStressLabel => 'Stress / fatigue level';

  @override
  String get checkinStressLow => 'Relaxed';

  @override
  String get checkinStressHigh => 'Very high';

  @override
  String get checkinSoreMusclesLabel => 'Sore muscles (optional)';

  @override
  String get checkinNotesLabel => 'Notes (optional)';

  @override
  String get checkinNotesHint => 'E.g. Broken sleep or long day at the PC';

  @override
  String get checkinSaveBtn => 'Save check-in';

  @override
  String get soreNeckUpperBack => 'Neck / Upper back';

  @override
  String get soreLowerBack => 'Lower back';

  @override
  String get soreChest => 'Chest';

  @override
  String get soreShoulders => 'Shoulders';

  @override
  String get soreQuads => 'Quads';

  @override
  String get soreHamstringsGlutes => 'Hamstrings / Glutes';

  @override
  String get soreArmsWrists => 'Arms / Wrists';

  @override
  String get workoutEyebrow => 'TRAINING';

  @override
  String get workoutHeadline => 'Sessions, routines & cardio';

  @override
  String get workoutFreeTitle => 'Free workout';

  @override
  String get workoutFreeSub => 'Live session';

  @override
  String get workoutCardioTitle => 'Log Cardio';

  @override
  String get workoutCardioSubDefault => 'Treadmill / MET';

  @override
  String workoutCardioSubRecent(int count) {
    return '$count recent';
  }

  @override
  String get workoutGenerateTitle => 'Generate routine';

  @override
  String get workoutGenerateSub => 'Offline assistant';

  @override
  String get workoutManualTitle => 'Create manual';

  @override
  String get workoutManualSub => 'Custom plan';

  @override
  String get workoutMyRoutinesHeader => 'My Routines';

  @override
  String get workoutEmptyRoutinesTitle => 'No saved routines yet';

  @override
  String get workoutEmptyRoutinesDesc =>
      'Generate a balanced offline plan in seconds based on your schedule and equipment, or build your own step by step.';

  @override
  String get workoutGeneratePlanBtn => 'Generate plan';

  @override
  String get workoutManualShortBtn => 'Manual';

  @override
  String get workoutBadgeGenerated => 'Generated';

  @override
  String get workoutBadgeManual => 'Manual';

  @override
  String workoutRoutineStats(int exercises, int sets) {
    return '$exercises exercises · $sets weekly sets';
  }

  @override
  String get workoutRecentSessionsHeader => 'Recent sessions';

  @override
  String workoutRecentSessionMeta(
    int sets,
    String volume,
    int minutes,
    int kcal,
  ) {
    return '$sets sets · $volume · $minutes min · $kcal kcal';
  }

  @override
  String get workoutCatalogHeader => 'Technique & catalog';

  @override
  String get workoutCatalogTitle => 'Exercise catalog';

  @override
  String workoutCatalogBadge(int count) {
    return '$count exercises · Offline';
  }

  @override
  String get workoutCatalogDesc =>
      'Explore posture guides, execution cues, common mistakes, fatigue levels and joint-friendly tags by muscle and equipment.';

  @override
  String get workoutCatalogExploreBtn => 'Explore full catalog';

  @override
  String get workoutRenameRoutineTitle => 'Rename routine';

  @override
  String get workoutRoutineNameLabel => 'Routine name';

  @override
  String get workoutDeleteRoutineTitle => 'Delete routine';

  @override
  String workoutDeleteRoutineConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String workoutDeleteRoutineConfirmDetail(String name) {
    return 'Are you sure you want to delete \"$name\"? This action cannot be undone.';
  }

  @override
  String get catalogSearchHint => 'Search exercise by name...';

  @override
  String get catalogClearSearchTooltip => 'Clear search';

  @override
  String get catalogFilterMuscle => 'Muscle';

  @override
  String get catalogFilterEquipment => 'Equipment';

  @override
  String catalogResultsCount(int count) {
    return '$count results';
  }

  @override
  String get catalogClearFilters => 'Clear filters';

  @override
  String get catalogEmptyTitle => 'No exercises match these filters';

  @override
  String get catalogEmptyDesc =>
      'Try another search term or reset active filters.';

  @override
  String get catalogShowAll => 'Show all';

  @override
  String exerciseFatigueBadge(String level) {
    return 'Fatigue: $level';
  }

  @override
  String get detailEyebrow => 'POSTURE & TECHNIQUE GUIDE';

  @override
  String get detailPostureCuesTitle => 'Posture cues';

  @override
  String get detailCommonMistakeTitle => 'Common mistake to avoid';

  @override
  String get detailWatchVideoBtn => 'Watch technique video';

  @override
  String get detailVideoDialogTitle => 'Technique video';

  @override
  String detailVideoDialogBody(String name) {
    return 'Open this link in your browser to watch the demonstration for $name:';
  }

  @override
  String get detailVisualBadge => 'GIF/WebP Animation';

  @override
  String get detailPrimaryMusclePrefix => 'Primary';

  @override
  String get pickerTitle => 'Add exercise from catalog';

  @override
  String get pickerSearchHint => 'Search exercise...';

  @override
  String get pickerAlreadyInDay => 'Already in this day';

  @override
  String get pickerViewTechniqueTooltip => 'View technique';

  @override
  String get routineDetailDaysHeader => 'Training days';

  @override
  String get routineDetailEmpty =>
      'This routine has no configured exercises yet.';

  @override
  String routineDetailDayLabel(int index, String name) {
    return 'Day $index: $name';
  }

  @override
  String routineDetailDayMeta(int exercises, int sets) {
    return '$exercises exercises · $sets sets';
  }

  @override
  String get routineDetailTapHint =>
      'Tap any exercise to open its visual posture and technique guide.';

  @override
  String routineDetailStartBtn(String dayName) {
    return 'Start workout · $dayName';
  }

  @override
  String get routineDetailEditTooltip => 'Edit routine';

  @override
  String routineDetailDaysPerWeek(int count) {
    return '$count days/wk';
  }

  @override
  String routineDetailComplementaryAdded(String exercise, String dayName) {
    return '$exercise added to $dayName.';
  }

  @override
  String routineExerciseRest(String time) {
    return 'Rest $time';
  }

  @override
  String get generatorTitleConfig => 'Generate offline routine';

  @override
  String get generatorTitlePreview => 'Routine preview';

  @override
  String get generatorBackTooltip => 'Back to setup';

  @override
  String get generatorStep1Badge => 'Step 1 of 2 · 100% offline engine';

  @override
  String get generatorStep2Badge => 'Step 2 of 2 · Review and save your plan';

  @override
  String get generatorDaysQuestion => 'How many days per week do you train?';

  @override
  String get generatorSplitFullBody => 'Auto split: Full Body';

  @override
  String get generatorSplitUpperLower => 'Auto split: Upper / Lower';

  @override
  String get generatorSplitPpl =>
      'Auto split: Push / Pull / Legs + Upper / Lower';

  @override
  String get generatorTimeTitle => 'Available time per session';

  @override
  String get generatorTimeDesc =>
      'Automatically scales exercise count and working sets.';

  @override
  String get generatorGoalTitle => 'Main goal';

  @override
  String get generatorGoalDesc => 'Sets target rep ranges and rest intervals.';

  @override
  String get generatorEquipmentTitle => 'Available equipment';

  @override
  String get generatorEquipmentDesc =>
      'Select one or more equipment options for your training space.';

  @override
  String get generatorPreviewBtn => 'Generate preview';

  @override
  String get generatorVariantBtn => 'Variant';

  @override
  String get generatorSaveBtn => 'Save routine';

  @override
  String get builderTitleCreate => 'Create manual routine';

  @override
  String get builderTitleEdit => 'Edit routine';

  @override
  String get builderNameHint => 'E.g. Custom Upper / Lower';

  @override
  String get builderDescLabel => 'Description (optional)';

  @override
  String get builderDescHint => 'Notes or focus of the routine';

  @override
  String get builderGoalLabel => 'Goal';

  @override
  String get builderDurationLabel => 'Estimated duration';

  @override
  String builderDaysHeader(int count) {
    return 'Days ($count)';
  }

  @override
  String get builderAddDay => 'Add day';

  @override
  String get builderDayNameLabel => 'Day name (e.g. Upper A, Lower B)';

  @override
  String get builderDeleteDayTooltip => 'Remove this day';

  @override
  String get builderDayExercisesHeader => 'Day exercises';

  @override
  String get builderReorderHint => 'Drag to reorder';

  @override
  String get builderEmptyDayTitle => 'No exercises in this day yet';

  @override
  String get builderEmptyDayDesc =>
      'Add exercises from the catalog to configure sets, reps and rest.';

  @override
  String get builderAddFromCatalogBtn => 'Add exercise from catalog';

  @override
  String get builderSaveChangesBtn => 'Save changes';

  @override
  String get builderValidationNoName => 'Enter a name for your routine.';

  @override
  String get builderValidationNoExercises =>
      'Add at least one exercise from the catalog before saving.';

  @override
  String get builderEditSetsTooltip => 'Adjust sets and reps';

  @override
  String get builderRemoveExerciseTooltip => 'Remove exercise';

  @override
  String get builderPrescriptionSets => 'Sets';

  @override
  String get builderPrescriptionRepsLabel => 'Target reps (e.g. 8-12 or 10)';

  @override
  String get builderPrescriptionRestLabel => 'Rest (seconds)';

  @override
  String get builderPrescriptionApply => 'Apply changes';

  @override
  String get activeWorkoutCloseTooltip => 'Close session';

  @override
  String get activeWorkoutFinishBtn => 'Finish';

  @override
  String get activeWorkoutFreeEmptyTitle => 'Free session ready to start';

  @override
  String get activeWorkoutFreeEmptyDesc =>
      'Add exercises from the catalog to log sets, view ghost history and activate the rest timer.';

  @override
  String get activeWorkoutAddExerciseBtn => 'Add exercise';

  @override
  String get activeWorkoutCoachBtn => 'AI Coach';

  @override
  String get activeWorkoutAskCoachTooltip => 'Ask AI Coach';

  @override
  String get activeWorkoutNotesLabel => 'Session notes (optional)';

  @override
  String get activeWorkoutNotesHint =>
      'Feelings, energy or adjustments for next time';

  @override
  String get activeWorkoutNoSetsWarning =>
      'Mark at least one set as completed before finishing.';

  @override
  String get activeWorkoutRestDoneMsg =>
      'Rest complete · Ready for your next set!';

  @override
  String get activeWorkoutExitTitle => 'Leave session?';

  @override
  String get activeWorkoutExitBody =>
      'You have logged sets in this session. Leaving now without finishing will discard your current progress.';

  @override
  String get activeWorkoutKeepTraining => 'Keep training';

  @override
  String get activeWorkoutDiscard => 'Discard session';

  @override
  String activeWorkoutTargetMeta(String reps, int seconds) {
    return 'Target: $reps reps · Rest ${seconds}s';
  }

  @override
  String get activeWorkoutSwapBtn => 'Swap';

  @override
  String get activeWorkoutTechniqueTooltip => 'View posture and technique';

  @override
  String get activeWorkoutColHistory => 'History';

  @override
  String get activeWorkoutColWeight => 'kg';

  @override
  String get activeWorkoutColReps => 'Reps';

  @override
  String activeWorkoutGhostPrefix(String weight, int reps) {
    return 'Last: $weight kg × $reps';
  }

  @override
  String get activeWorkoutAddSetBtn => 'Add set';

  @override
  String get activeWorkoutCompleteSetTooltip => 'Complete set';

  @override
  String get activeWorkoutUncheckSetTooltip => 'Unmark set';

  @override
  String activeWorkoutSwappedToday(String name) {
    return 'Swapped to $name for today only.';
  }

  @override
  String activeWorkoutSwappedRoutine(String name) {
    return 'Swapped to $name and updated in the routine.';
  }

  @override
  String get activeWorkoutComplementaryTitle =>
      'Complementary finishers for your session';

  @override
  String activeWorkoutExerciseAdded(String name) {
    return '$name added to session.';
  }

  @override
  String get activeWorkoutSummaryTitle => 'Workout saved!';

  @override
  String get activeWorkoutSummaryDuration => 'Duration';

  @override
  String get activeWorkoutSummarySets => 'Sets';

  @override
  String get activeWorkoutSummaryVolume => 'Volume';

  @override
  String get activeWorkoutSummaryCalories => 'Est. calories';

  @override
  String get restTimerActive => 'Rest active';

  @override
  String get restTimerSkip => 'Skip';

  @override
  String get cardioTitle => 'Cardio & treadmill';

  @override
  String get cardioFormHeader => 'Log cardio session';

  @override
  String get cardioDurationLabel => 'Duration (minutes)';

  @override
  String get cardioSpeedLabel => 'Speed (km/h)';

  @override
  String get cardioInclineLabel => 'Incline (%)';

  @override
  String get cardioDistanceLabel => 'Distance (km, opt.)';

  @override
  String get cardioStepsLabel => 'Steps (opt.)';

  @override
  String get cardioCaloriesLabel => 'Estimated calories (kcal)';

  @override
  String get cardioCaloriesManual => 'Manually edited';

  @override
  String get cardioCaloriesAuto => 'Auto-estimated via MET formula';

  @override
  String get cardioRecalculate => 'Recalculate';

  @override
  String get cardioNotesLabel => 'Notes (optional)';

  @override
  String get cardioNotesHint => 'E.g. Post-leg Zone 2 walk';

  @override
  String get cardioSaveBtn => 'Save cardio session';

  @override
  String get cardioInvalidDuration => 'Enter a valid duration in minutes.';

  @override
  String cardioSavedMsg(String type, int kcal) {
    return '$type session saved ($kcal est. kcal).';
  }

  @override
  String get cardioRecentHeader => 'Recent sessions';

  @override
  String get cardioEmptyHistory =>
      'No cardio sessions logged yet. Save your first walk or treadmill session above.';

  @override
  String get cardioDeleteTooltip => 'Delete session';

  @override
  String cardioInclineTag(String value) {
    return '$value% incl.';
  }

  @override
  String cardioStepsTag(int steps) {
    return '$steps steps';
  }

  @override
  String get swapEyebrow => 'LIVE SWAP · OFFLINE';

  @override
  String swapTitle(String name) {
    return 'Swap $name';
  }

  @override
  String get swapTodayOnly => 'Today only';

  @override
  String get swapUpdateRoutine => 'Update routine';

  @override
  String get swapNoAlternatives =>
      'No additional alternatives found for that criterion.';

  @override
  String get swapAskWhy => 'Why?';

  @override
  String get swapUseReplacement => 'Use swap';

  @override
  String get complementaryDefaultTitle => 'Suggested complementary exercises';

  @override
  String get complementaryBadge => 'Balance';

  @override
  String coachSheetTitle(String session) {
    return 'AI Coach · $session';
  }

  @override
  String get coachSheetSubtitle =>
      'Gemini BYOK with automatic offline fallback';

  @override
  String get coachQuickPromptsLabel => 'Quick prompts';

  @override
  String get coachQuickPrompt1 =>
      'I only have 30 min today and my lower back feels tight';

  @override
  String get coachQuickPrompt2 =>
      'I feel fatigued today, how should I adapt the session?';

  @override
  String get coachQuickPrompt3 => 'My wrist hurts a bit, what should I swap?';

  @override
  String get coachInputLabel =>
      'How do you feel or what do you need to adjust today?';

  @override
  String get coachInputHint =>
      'E.g. Only 30 min today and lower back feels sore';

  @override
  String get coachSubmitBtn => 'Ask AI Coach';

  @override
  String get coachSubmittingBtn => 'Consulting...';

  @override
  String get mobilityEyebrow => 'POSTURAL MOBILITY';

  @override
  String get mobilityHeadline => 'Guided micro-routines (5–8 min)';

  @override
  String mobilityWeeklyBadge(int count) {
    return '$count this wk';
  }

  @override
  String get mobilityReminderCardTitle => 'Daily break reminder';

  @override
  String mobilityReminderScheduled(String time) {
    return 'Scheduled at $time (tap to change)';
  }

  @override
  String mobilityReminderOptional(String time) {
    return 'Optional · tap to choose time ($time)';
  }

  @override
  String get mobilityEmptyCategory => 'No micro-routines in this category yet.';

  @override
  String get mobilityStartGuidedBtn => 'Start guided session';

  @override
  String get mobilityPlayerNoSteps =>
      'This micro-routine has no configured steps.';

  @override
  String get mobilityPlayerPaused => 'Paused';

  @override
  String get mobilityPlayerRunning => 'Running';

  @override
  String get mobilityPlayerRightSide => 'Right side · second half';

  @override
  String get mobilityPlayerLeftSide => 'Left side · switch halfway';

  @override
  String mobilityPlayerNextLabel(String title) {
    return 'Next: $title';
  }

  @override
  String get mobilityPlayerPrev => 'Previous';

  @override
  String get mobilityPlayerPause => 'Pause';

  @override
  String get mobilityPlayerResume => 'Resume';

  @override
  String get mobilityPlayerNextTooltip => 'Next';

  @override
  String get mobilityPlayerFinishTooltip => 'Finish';

  @override
  String get mobilityPlayerDoneTitle => 'Break completed!';

  @override
  String mobilityPlayerDoneBody(String name, int steps, String duration) {
    return 'You completed \"$name\" ($steps steps · $duration). Logged to your local history.';
  }

  @override
  String get progressEyebrow => 'ANALYTICS';

  @override
  String get progressHeadline => 'Volume, 1RM & recovery';

  @override
  String get progressRefreshTooltip => 'Refresh analytics';

  @override
  String get progressRange7d => '7D';

  @override
  String get progressRange30d => '30D';

  @override
  String get progressRange90d => '90D';

  @override
  String get progressRangeAll => 'All';

  @override
  String get progressKpiWorkouts => 'Workouts';

  @override
  String get progressKpiVolume => 'Total volume';

  @override
  String get progressKpiCardio => 'Cardio';

  @override
  String get progressKpiStreak => 'Current streak';

  @override
  String progressStreakDays(int days) {
    return '$days d';
  }

  @override
  String get progressConsistencyTitle => 'Consistency (7D / 30D)';

  @override
  String progressConsistencyStrength(int d7, int d30) {
    return 'Strength: $d7 / $d30';
  }

  @override
  String progressConsistencyCardio(int d7, int d30) {
    return 'Cardio: ${d7}m / ${d30}m';
  }

  @override
  String progressConsistencyMobility(int d7, int d30) {
    return 'Mobility: ${d7}m / ${d30}m';
  }

  @override
  String progressConsistencyCheckins(int d7, int d30) {
    return 'Check-ins: $d7 / $d30';
  }

  @override
  String get progressWeeklyVolumeTitle => 'Weekly volume';

  @override
  String progressWeeklyVolumePeak(String value) {
    return 'Peak $value kg';
  }

  @override
  String get progressWeeklyVolumeSubtitle =>
      'Weekly sum of weight × reps in completed sessions.';

  @override
  String get progressWeeklyVolumeEmpty =>
      'Log your first strength session to see your weekly volume trend.';

  @override
  String get progressMuscleTitle => 'Muscle group distribution';

  @override
  String get progressMuscleSubtitle =>
      'Effective sets and accumulated volume by primary muscle.';

  @override
  String get progressMuscleEmpty =>
      'Complete sets in a session to see the balance across muscle groups.';

  @override
  String progressMuscleRowMeta(int sets, String volume) {
    return '$sets sets · $volume kg';
  }

  @override
  String get progressExerciseTitle => 'Exercise progression';

  @override
  String progressExercisePrBadge(String value) {
    return 'PR $value';
  }

  @override
  String get progressExerciseLabel => 'Exercise';

  @override
  String progressExercisePrDetail(String weight, int reps, String oneRm) {
    return 'Current PR: $weight × $reps · Est. 1RM $oneRm';
  }

  @override
  String get progressMetric1Rm => 'Est. 1RM (Epley)';

  @override
  String get progressMetricMaxWeight => 'Max weight';

  @override
  String get progressExerciseEmpty =>
      'Log 2 sessions of this exercise to see your progress curve.';

  @override
  String progressExerciseSingle(String weight) {
    return 'You have 1 logged session ($weight). Log a second session to see your progress curve.';
  }

  @override
  String get progressSleepTitle => 'Sleep & Readiness vs. Performance';

  @override
  String progressSleepAvgBadge(String hours) {
    return '$hours h avg.';
  }

  @override
  String get progressSleepSubtitle =>
      'Average volume lifted on days matched with your morning check-in.';

  @override
  String get progressSleepByReadiness => 'By Readiness';

  @override
  String get progressSleepByHours => 'By sleep hours';

  @override
  String get progressSleepEmpty =>
      'Log your morning check-in on the Today tab on workout days to see how rest impacts volume lifted.';

  @override
  String progressSleepRangeLabel(String range) {
    return 'Sleep $range';
  }

  @override
  String progressSleepPerSession(String volume, int count) {
    return '$volume kg/sess. ($count)';
  }

  @override
  String get progressSleepNoSessions => 'No sessions';

  @override
  String get muscleChest => 'Chest';

  @override
  String get muscleBack => 'Back';

  @override
  String get muscleShoulders => 'Shoulders';

  @override
  String get muscleQuads => 'Quads';

  @override
  String get muscleHamstringsGlutes => 'Hamstrings / Glutes';

  @override
  String get muscleBiceps => 'Biceps';

  @override
  String get muscleTriceps => 'Triceps';

  @override
  String get muscleCore => 'Core';

  @override
  String get patternHorizontalPush => 'Horizontal push';

  @override
  String get patternVerticalPush => 'Vertical push';

  @override
  String get patternHorizontalPull => 'Horizontal pull';

  @override
  String get patternVerticalPull => 'Vertical pull';

  @override
  String get patternKneeDominant => 'Knee dominant';

  @override
  String get patternHipHinge => 'Hip hinge';

  @override
  String get patternCore => 'Core';

  @override
  String get patternIsolation => 'Isolation';

  @override
  String get equipBarbell => 'Barbell';

  @override
  String get equipDumbbells => 'Dumbbells';

  @override
  String get equipCable => 'Cable';

  @override
  String get equipMachine => 'Machine';

  @override
  String get equipBodyweight => 'Bodyweight';

  @override
  String get equipBand => 'Band';

  @override
  String get equipFullGym => 'Full gym';

  @override
  String get fatigueLow => 'Low';

  @override
  String get fatigueMedium => 'Medium';

  @override
  String get fatigueHigh => 'High';

  @override
  String get jointLowBackSafe => 'Lower-back safe';

  @override
  String get jointWristFriendly => 'Wrist-friendly';

  @override
  String get jointKneeFriendly => 'Knee-friendly';

  @override
  String get jointShoulderFriendly => 'Shoulder-friendly';

  @override
  String get jointElbowFriendly => 'Elbow-friendly';

  @override
  String get goalRecomposition => 'Recomposition';

  @override
  String get goalStrength => 'Strength';

  @override
  String get goalHypertrophy => 'Hypertrophy';

  @override
  String get goalEndurance => 'Endurance';

  @override
  String get cardioTreadmill => 'Treadmill';

  @override
  String get cardioWalk => 'Walk';

  @override
  String get cardioBike => 'Bike';

  @override
  String get cardioElliptical => 'Elliptical';

  @override
  String get cardioOther => 'Other';

  @override
  String get swapReasonNoEquip => 'No equipment';

  @override
  String get swapReasonNoEquipDesc => 'Equipment busy or unavailable';

  @override
  String get swapReasonLowerFatigue => 'Lower fatigue';

  @override
  String get swapReasonLowerFatigueDesc =>
      'Accumulated fatigue or low energy today';

  @override
  String get swapReasonLowBack => 'Protect lower back';

  @override
  String get swapReasonLowBackDesc => 'Lower-back friendly alternatives';

  @override
  String get swapReasonWrists => 'Protect wrists';

  @override
  String get swapReasonWristsDesc => 'Lower joint stress on wrists';

  @override
  String get swapReasonKnees => 'Protect knees';

  @override
  String get swapReasonKneesDesc => 'Lower load or impact on knees';

  @override
  String get mobilityCatNeckBack => 'Neck & back';

  @override
  String get mobilityCatHips => 'Hips';

  @override
  String get mobilityCatWrists => 'Wrists';

  @override
  String get mobilityCatWarmup => 'Warm-up';

  @override
  String get mobilityCatCooldown => 'Cool-down';

  @override
  String get impactLow => 'Low impact';

  @override
  String get impactMedium => 'Medium impact';

  @override
  String get impactHigh => 'High impact';

  @override
  String get envGym => 'Gym';

  @override
  String get envPark => 'Park';

  @override
  String get envHome => 'Home';

  @override
  String get envPool => 'Pool';

  @override
  String get catalogFilterEnvironment => 'Environment';

  @override
  String get setTypeNormal => 'Normal';

  @override
  String get setTypeWarmup => 'Warm-up';

  @override
  String get setTypeDropset => 'Drop set';

  @override
  String get setTypeFailure => 'Failure';

  @override
  String get setTypeMyorep => 'Myo-rep';

  @override
  String get setTypePickerTitle => 'Set type';

  @override
  String get setTypeWarmupNote => 'Excluded from effective volume, 1RM & PRs';

  @override
  String get supersetLinkTooltip => 'Link superset group';

  @override
  String supersetBadge(String group) {
    return 'Superset $group';
  }

  @override
  String get supersetNone => 'No superset';

  @override
  String get activeWorkoutTapToFillTooltip =>
      'Tap to fill previous weight & reps';

  @override
  String get activeWorkoutPlateCalcTooltip => 'Plate calculator';

  @override
  String get plateCalcEyebrow => 'BARBELL LOADER';

  @override
  String get plateCalcTitle => 'Plate Calculator';

  @override
  String get plateCalcTargetWeight => 'Target total weight (kg)';

  @override
  String get plateCalcBarWeight => 'Bar weight';

  @override
  String get plateCalcCustomBar => 'Custom';

  @override
  String get plateCalcCustomBarLabel => 'Custom bar (kg)';

  @override
  String get plateCalcPerSideTitle => 'Plates per side';

  @override
  String get plateCalcBarOnly => 'Bar only — no plates needed.';

  @override
  String get plateCalcBelowBar =>
      'Target weight is below the selected bar weight.';

  @override
  String plateCalcAchievable(String weight) {
    return 'Loaded total: $weight kg';
  }

  @override
  String plateCalcRemainderNote(String diff) {
    return 'Closest load using 1.25 kg plates ($diff kg difference).';
  }

  @override
  String plateCalcApplyBtn(String weight) {
    return 'Apply $weight kg to set';
  }

  @override
  String get settingsBodyProfileSection => 'Body profile & joint protection';

  @override
  String get settingsBodyWeightLabel => 'Body weight (kg)';

  @override
  String get settingsHeightLabel => 'Height (cm, optional)';

  @override
  String get settingsSaveProfileBtn => 'Save profile';

  @override
  String get settingsProfileSavedMsg => 'Body profile saved locally.';

  @override
  String settingsBmiLabel(String bmi) {
    return 'BMI $bmi';
  }

  @override
  String get settingsJointSafeTitle => 'Joint-safe / Low-impact mode';

  @override
  String get settingsJointSafeSubtitle =>
      'Prioritizes low-impact movements and warns about heavy knee load.';

  @override
  String get settingsJointSafeAutoNote =>
      'Auto-enabled for BMI ≥ 30: favors controlled machines, bike, elliptical, and pool options.';

  @override
  String get generatorEnvironmentTitle => 'Training environment';

  @override
  String get generatorEnvironmentDesc =>
      'Filter exercises by Gym, Park, Home, or Pool (aquatic low-impact).';

  @override
  String get generatorJointSafeTitle => 'Joint-safe / Low-impact mode';

  @override
  String get generatorJointSafeDesc =>
      'Avoids high knee-impact lifts and favors controlled or aquatic options.';

  @override
  String get swapJointSafeBanner =>
      'Joint-safe mode active: avoiding high knee load. Showing low-impact, machine, or pool alternatives first.';

  @override
  String progressionIncreaseWeightChip(String weight, int reps) {
    return 'Today: $weight kg × $reps';
  }

  @override
  String progressionIncreaseRepsChip(String weight) {
    return 'Keep $weight kg · aim +1 rep';
  }

  @override
  String progressionMiniDeloadChip(String weight, int reps) {
    return 'Mini-deload: $weight kg × $reps (-1 set)';
  }

  @override
  String progressionMesocycleDeloadChip(
    String weight,
    int reps,
    int setsDelta,
  ) {
    return 'Deload week: $weight kg × $reps ($setsDelta sets)';
  }

  @override
  String progressionAppliedMsg(String weight, int reps) {
    return 'Applied target: $weight kg × $reps';
  }

  @override
  String get progressionApplyTooltip =>
      'Tap to apply today\'s target to incomplete sets';

  @override
  String get setRirSectionTitle => 'Effort (RIR / RPE)';

  @override
  String get setRirNone => 'None';

  @override
  String setRirLabel(int rir) {
    return 'RIR $rir';
  }

  @override
  String setRirOption(int rir, int rpe) {
    return 'RIR $rir · RPE $rpe';
  }

  @override
  String get mesocycleSectionTitle => 'Active mesocycle';

  @override
  String get mesocycleEmptyTitle => 'No active mesocycle';

  @override
  String get mesocycleEmptyDesc =>
      'Plan a 4–6 week block with an automatic deload week to manage fatigue.';

  @override
  String get mesocycleCreateBtn => 'Create mesocycle';

  @override
  String mesocycleWeekProgress(int current, int total) {
    return 'Week $current of $total';
  }

  @override
  String get mesocyclePhaseAccumulation => 'Accumulation phase';

  @override
  String get mesocyclePhaseDeload => 'Deload week';

  @override
  String get mesocyclePhasePaused => 'Paused';

  @override
  String mesocycleDeloadBanner(int current, int total) {
    return 'Deload week ($current/$total): load (~12.5%) and working sets automatically reduced to dissipate fatigue.';
  }

  @override
  String get mesocycleAdvanceWeekBtn => 'Next week';

  @override
  String get mesocyclePauseBtn => 'Pause';

  @override
  String get mesocycleResumeBtn => 'Resume';

  @override
  String get mesocycleRestartBtn => 'Restart';

  @override
  String get mesocycleDialogTitle => 'Configure mesocycle';

  @override
  String get mesocycleNameLabel => 'Mesocycle name';

  @override
  String get mesocycleDefaultName => 'Hypertrophy Block';

  @override
  String get mesocycleWeeksLabel => 'Block length (weeks)';

  @override
  String get mesocycleIncludeDeloadLabel => 'Include deload in final week';

  @override
  String get mesocycleNotesLabel => 'Notes (optional)';

  @override
  String get bodyMapTitle => 'Muscle Recovery Map';

  @override
  String get bodyMapSubtitle =>
      'Tap any muscle to inspect recovery, 7-day sets and matching exercises.';

  @override
  String get bodyMapFrontView => 'Front';

  @override
  String get bodyMapBackView => 'Back';

  @override
  String get bodyMapStatusFresh => 'Fresh';

  @override
  String get bodyMapStatusRecovering => 'Recovering';

  @override
  String get bodyMapStatusFatigued => 'Fatigued';

  @override
  String bodyMapRecoveryPercent(int percent) {
    return '$percent% recovered';
  }

  @override
  String bodyMapLastTrained(String when) {
    return 'Last trained: $when';
  }

  @override
  String get bodyMapNeverTrained => 'Not trained in recent sessions';

  @override
  String bodyMapHoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String bodyMapDaysAgo(int days) {
    return '${days}d ago';
  }

  @override
  String bodyMapWeeklySets(int sets) {
    return '$sets effective sets (last 7d)';
  }

  @override
  String get bodyMapSoreTag => 'Reported sore in morning check-in';

  @override
  String bodyMapViewExercisesBtn(String muscle) {
    return 'Explore $muscle exercises';
  }

  @override
  String get bodyMapLowImpactApplied =>
      'Low-impact filter applied automatically';

  @override
  String get bodyZoneChest => 'Chest';

  @override
  String get bodyZoneBack => 'Back';

  @override
  String get bodyZoneShoulders => 'Shoulders';

  @override
  String get bodyZoneBiceps => 'Biceps';

  @override
  String get bodyZoneTriceps => 'Triceps';

  @override
  String get bodyZoneForearms => 'Forearms';

  @override
  String get bodyZoneCore => 'Core';

  @override
  String get bodyZoneQuads => 'Quads';

  @override
  String get bodyZoneHamstrings => 'Hamstrings';

  @override
  String get bodyZoneGlutes => 'Glutes';

  @override
  String get bodyZoneCalves => 'Calves';

  @override
  String todayBodyMapSummary(int fresh, int recovering, int fatigued) {
    return 'Recovery map: $fresh fresh · $recovering recovering · $fatigued fatigued';
  }

  @override
  String get visualGuidePhaseStart => 'Phase 1 · Start';

  @override
  String get visualGuidePhaseExecution => 'Phase 2 · Execution';

  @override
  String get visualGuidePause => 'Pause';

  @override
  String get visualGuideResume => 'Resume';

  @override
  String visualGuideSpeed(String speed) {
    return 'Speed $speed';
  }

  @override
  String get visualGuideOfflineLabel => 'Offline vector guide';

  @override
  String get workoutScanPhotoTitle => 'Scan routine / machines (Photo)';

  @override
  String get workoutScanPhotoSub => 'Offline OCR for park signs & gym boards';

  @override
  String get scannerTitle => 'Photo Routine Scanner';

  @override
  String get scannerStep1Badge => 'STEP 1 · CAPTURE OR PASTE';

  @override
  String get scannerStep2Badge => 'STEP 2 · REVIEW DETECTED ITEMS';

  @override
  String get scannerIntroTitle =>
      'Turn any park sign or printed routine into a workout';

  @override
  String get scannerIntroDesc =>
      'Snap a photo of outdoor park stations, gym machines, or a written routine. Offline OCR maps items directly to your FormLab catalog.';

  @override
  String get scannerCameraBtn => 'Take photo';

  @override
  String get scannerGalleryBtn => 'Choose from gallery';

  @override
  String get scannerPasteBtn => 'Paste or type text manually';

  @override
  String get scannerPasteHint =>
      'Example: ELLIPTICAL, WALK, LEGS, ARMS, ROWER, PULL-UP BARS';

  @override
  String get scannerAnalyzeTextBtn => 'Analyze text';

  @override
  String get scannerProcessing => 'Reading text offline...';

  @override
  String get scannerPermissionError =>
      'Camera or gallery access was denied. You can retry or paste the sign text manually below.';

  @override
  String get scannerNoTextError =>
      'No readable text was detected in the photo. Try a clearer shot or paste the text manually.';

  @override
  String get scannerNoMatchesError =>
      'Text was read, but no matching machines or exercises were recognized. Try editing or pasting clearer names.';

  @override
  String scannerDetectedEnv(String env) {
    return 'Detected: $env';
  }

  @override
  String get scannerCardioSectionTitle => 'Cardio equipment detected';

  @override
  String get scannerCardioSectionDesc => 'Separated into your Cardio module:';

  @override
  String get scannerLogCardioBtn => 'Log cardio';

  @override
  String scannerExercisesSectionTitle(int count) {
    return 'Detected exercises ($count)';
  }

  @override
  String scannerDetectedTag(String raw) {
    return 'Detected: \"$raw\"';
  }

  @override
  String get scannerJointSafeAdjusted => 'Adjusted for low impact';

  @override
  String get scannerSwapExerciseBtn => 'Change';

  @override
  String get scannerDefaultWeightLabel => 'Start weight';

  @override
  String get scannerCreateRoutineBtn => 'Create routine';

  @override
  String get scannerRoutineCreatedMsg =>
      'Scanned routine saved and ready to train!';

  @override
  String get scannerRetryBtn => 'Scan another photo';

  @override
  String scannerDefaultRoutineName(String env) {
    return '$env · Scanned Routine';
  }

  @override
  String get drawerSubtitle => 'Adaptive Training · Offline-First';

  @override
  String get drawerSettingsHeader => 'Settings submenu';

  @override
  String get settingsCategoryAll => 'All';

  @override
  String get settingsCategoryAppearance => 'Appearance & Language';

  @override
  String get settingsCategoryProfile => 'Profile & Joint Safety';

  @override
  String get settingsCategoryTraining => 'Training & Mesocycles';

  @override
  String get settingsCategoryIntegrations => 'Integrations & Wearables';

  @override
  String get settingsLoadIncrementsTitle => 'Default load increments';

  @override
  String get settingsLoadIncrementsSubtitle =>
      'Barbell & compounds: +2.5 kg · Dumbbells & isolation: +1.25 kg (used by double progression).';

  @override
  String get settingsHealthConnectSyncBtn => 'Sync Health Connect now';

  @override
  String get settingsHealthConnectSyncing => 'Syncing biometrics...';

  @override
  String get healthConnectSyncedBadge => 'Synced with Health Connect';

  @override
  String healthConnectBiometricsSummary(String sleep, String rhr, String hrv) {
    return 'Sleep $sleep · RHR $rhr · HRV $hrv';
  }

  @override
  String get healthConnectUnavailableMsg =>
      'Health Connect is not installed or unavailable on this device. Manual check-in remains active.';

  @override
  String get healthConnectDeniedMsg =>
      'Health Connect permissions were not granted. You can still use manual check-in.';

  @override
  String get healthConnectNoDataMsg =>
      'Connected to Health Connect, but no sleep/RHR/HRV records were found in the last 24h.';

  @override
  String get healthConnectSyncedMsg =>
      'Biometrics synced from Health Connect and ready for today\'s check-in.';

  @override
  String get checkinHealthConnectEditNote =>
      'Pre-filled from Health Connect. You can adjust any value manually.';

  @override
  String get settingsWearOsTitle => 'Wear OS Companion';

  @override
  String get settingsWearOsDesc =>
      'Standalone watch module (wear_os/) using WearSyncPayload JSON over Wear Data Layer API.';

  @override
  String get settingsWearOsCheckBtn => 'Check watch connection';

  @override
  String get settingsWearOsConnectedMsg =>
      'Wear OS watch connected and ready to receive active workouts.';

  @override
  String get settingsWearOsDisconnectedMsg =>
      'No Wear OS watch paired right now. Data Layer bridge (com.zonocapensis.formlab/wear_sync) is ready.';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsGeminiTestBtn => 'Test';

  @override
  String get settingsGeminiTestingBtn => 'Testing...';

  @override
  String settingsGeminiTestSuccess(String model) {
    return 'Connected to Gemini successfully · Model: $model';
  }

  @override
  String get settingsGeminiTestMissingKey =>
      'Enter a Gemini API Key first to test the connection.';

  @override
  String settingsGeminiTestErrorHttp(int code, String reason) {
    return 'HTTP $code: $reason';
  }

  @override
  String settingsGeminiTestErrorNetwork(String reason) {
    return 'Connection failed: $reason';
  }

  @override
  String get settingsGeminiModelLabel => 'Active Gemini model';

  @override
  String get settingsGeminiModelHint =>
      'Tap Test to discover available models for your API key.';

  @override
  String settingsGeminiModelSavedMsg(String model) {
    return 'Gemini model updated: $model';
  }

  @override
  String get trainingGoalLabel => 'Training goal';

  @override
  String get trainingGoalFatLoss => 'Fat loss';

  @override
  String get trainingGoalRecomposition => 'Recomposition';

  @override
  String get trainingGoalMuscleGain => 'Muscle gain';

  @override
  String get trainingGoalMaintenance => 'Maintenance';

  @override
  String get muscleLevelLabel => 'Muscle base / experience';

  @override
  String get muscleLevelBeginner => 'Beginner';

  @override
  String get muscleLevelIntermediate => 'Intermediate';

  @override
  String get muscleLevelAdvanced => 'Advanced';

  @override
  String get bodyFatLabel => 'Body fat % (optional)';

  @override
  String get bodyCompSelfLabel => 'Body composition (if % unknown)';

  @override
  String get bodyCompLeanAthletic => 'Lean / Athletic';

  @override
  String get bodyCompAverage => 'Average';

  @override
  String get bodyCompHighFat => 'High body fat / Overweight';

  @override
  String get macrolabImportProfileBtn => 'Import profile from MacroLab';

  @override
  String get macrolabImportDialogTitle => 'Import MacroLab profile';

  @override
  String get macrolabImportDialogDesc =>
      'Paste the MacroLab JSON or a formlab://profile?... link to sync weight, height, body fat, goal and muscle base.';

  @override
  String get macrolabImportApplyBtn => 'Import & apply';

  @override
  String get macrolabImportInvalidMsg =>
      'Could not parse MacroLab JSON or formlab://profile link. Check the format and try again.';

  @override
  String get macrolabImportSuccessMsg =>
      'Profile synced from MacroLab and exercise recommendations updated.';

  @override
  String get macrolabImportNewerLocalTitle => 'Local profile is newer';

  @override
  String get macrolabImportNewerLocalDesc =>
      'Your local FormLab profile was updated more recently than this MacroLab payload. Do you want to overwrite it anyway?';

  @override
  String get macrolabImportOverwriteBtn => 'Overwrite anyway';

  @override
  String get macrolabImportKeepLocalBtn => 'Keep local';

  @override
  String macrolabLastSyncLabel(String timestamp) {
    return 'Last MacroLab sync: $timestamp';
  }

  @override
  String get macrolabDeepLinkIncomingTitle => 'Sync profile from MacroLab?';

  @override
  String get profileStrategyLowImpact => 'Low-impact joint protection';

  @override
  String get profileStrategyRecomp => 'Controlled compounds · 60–90s rest';

  @override
  String get profileStrategyHypertrophy =>
      'Heavy compounds & progressive overload';

  @override
  String get profileStrategyStandard => 'Balanced standard plan';

  @override
  String profileAdaptedFromMacroLabBanner(String goal, String strategy) {
    return 'Adapted to your MacroLab profile: $goal · $strategy';
  }

  @override
  String profileAdaptedBanner(String goal, String strategy) {
    return 'Adapted to your profile: $goal · $strategy';
  }

  @override
  String get profileHighBmiMuscularNote =>
      'High BMI with lean/muscular composition detected: heavy compounds stay enabled (no forced low-impact penalty).';

  @override
  String get profileLowImpactCardioHint =>
      'Suggested low-impact cardio: elliptical, walking, bike or pool.';

  @override
  String get catalogProfileLowImpactHint =>
      'Profile recommends low-impact exercises';

  @override
  String get workoutDraftTitle => 'You have an unfinished session';

  @override
  String workoutDraftSubtitle(
    String dayName,
    int completedSets,
    int exercises,
  ) {
    return '$dayName · $completedSets sets logged · $exercises exercises';
  }

  @override
  String get workoutDraftResumeBtn => 'Resume';

  @override
  String get workoutDraftDiscardBtn => 'Discard';

  @override
  String get workoutDraftLaterBtn => 'Later';

  @override
  String workoutDraftDiscardConfirm(String dayName) {
    return 'Discard your unfinished session \"$dayName\"? Saved draft progress will be removed.';
  }

  @override
  String get customExerciseCreateBtn => 'Create exercise';

  @override
  String get customExerciseEditTitle => 'Edit custom exercise';

  @override
  String get customExerciseCreateTitle => 'New custom exercise';

  @override
  String get customExerciseNameLabel => 'Exercise name';

  @override
  String get customExerciseNameRequired => 'Enter a name for the exercise';

  @override
  String get customExercisePrimaryMuscle => 'Primary muscle';

  @override
  String get customExerciseSecondaryMuscles => 'Secondary muscles (optional)';

  @override
  String get customExerciseEquipment => 'Equipment';

  @override
  String get customExerciseEnvironment => 'Environment';

  @override
  String get customExerciseImpact => 'Joint impact level';

  @override
  String get customExerciseBadge => 'Custom';

  @override
  String get customExerciseSavedMsg => 'Custom exercise saved.';

  @override
  String get customExerciseDeletedMsg => 'Custom exercise deleted.';

  @override
  String get customExerciseDeleteInUseMsg =>
      'Cannot delete because it is used in saved routines or workouts.';

  @override
  String customExerciseDeleteConfirm(String name) {
    return 'Delete custom exercise \"$name\"?';
  }

  @override
  String get settingsWeightUnitTitle => 'Weight unit';

  @override
  String get settingsWeightUnitSubtitle =>
      'Display weights in kg or lb (stored internally in kg for data integrity).';

  @override
  String get settingsWakelockTitle => 'Keep screen awake during workouts';

  @override
  String get settingsWakelockSubtitle =>
      'Prevents screen lock while an active workout session is open.';

  @override
  String get settingsRestNotifTitle => 'Rest timer background alerts';

  @override
  String get settingsRestNotifSubtitle =>
      'Schedule a local notification when rest completes (Android 13+ permission).';

  @override
  String get restNotifTitle => 'Rest finished!';

  @override
  String restNotifBody(String exercise) {
    return 'Time for your next set of $exercise.';
  }

  @override
  String get settingsBackupSection => 'Data & Backups';

  @override
  String get settingsBackupDesc =>
      'Export or restore your local routines, workouts, check-ins, mesocycles and custom exercises. Gemini API keys are never exported.';

  @override
  String get settingsBackupExportJsonBtn => 'Export full backup (JSON)';

  @override
  String get settingsBackupRestoreJsonBtn => 'Restore backup (JSON)';

  @override
  String get settingsBackupExportCsvBtn => 'Export workouts (CSV)';

  @override
  String get settingsBackupExportedMsg => 'Backup ready to save or share.';

  @override
  String get settingsBackupCsvExportedMsg =>
      'Workouts CSV ready to open in Excel or Sheets.';

  @override
  String get settingsBackupRestoreDialogTitle => 'Restore FormLab backup';

  @override
  String get settingsBackupRestorePickFileBtn => 'Choose .json file';

  @override
  String get settingsBackupRestoreOrPaste => 'Or paste backup JSON below:';

  @override
  String get settingsBackupRestoreInvalidMsg =>
      'Invalid FormLab backup JSON file.';

  @override
  String get settingsBackupRestorePreviewTitle => 'Confirm restore';

  @override
  String settingsBackupRestorePreviewSummary(
    int routines,
    int sessions,
    int sets,
    int checkins,
    int mesocycles,
    int customExercises,
  ) {
    return 'Found $routines routines, $sessions sessions ($sets sets), $checkins check-ins, $mesocycles mesocycles and $customExercises custom exercises. Existing records are preserved.';
  }

  @override
  String get settingsBackupRestoreConfirmBtn => 'Restore & merge';

  @override
  String settingsBackupRestoreSuccessMsg(
    int routines,
    int sessions,
    int customExercises,
  ) {
    return 'Backup restored: +$routines routines, +$sessions sessions, +$customExercises custom exercises.';
  }

  @override
  String get medicalDisclaimerTitle => 'Health & safety notice';

  @override
  String get medicalDisclaimerBody =>
      'Training, low-impact, and AI Coach recommendations are for informational purposes only and do not substitute professional medical or physiotherapy advice.';

  @override
  String get equipKettlebell => 'Kettlebell';

  @override
  String get patternLowImpactCardio => 'Low-impact cardio';

  @override
  String get difficultyBeginner => 'Beginner';

  @override
  String get difficultyIntermediate => 'Intermediate';

  @override
  String get difficultyAdvanced => 'Advanced';

  @override
  String get detailMusclesTitle => 'Target muscles';

  @override
  String get detailPrimaryMuscleLabel => 'Primary';

  @override
  String get detailSecondaryMusclesLabel => 'Secondary';

  @override
  String get settingsBackupPhotosLocalNote =>
      'Body measurements are included in JSON backups; private progress photos remain strictly stored on this device.';

  @override
  String get bodyTrackingSectionTitle => 'Body measurements & progress';

  @override
  String get bodyTrackingSectionSubtitle =>
      'Objective, private tracking stored exclusively on your device.';

  @override
  String get bodyTrackingTabMeasurements => 'Measurements';

  @override
  String get bodyTrackingTabPhotos => 'Private photos';

  @override
  String get bodyMeasurementAddBtn => 'Log measurements';

  @override
  String get bodyMeasurementFormTitle => 'Log body measurements';

  @override
  String get bodyMeasurementFormOptionalHint =>
      'All fields are optional. Fill in only what you want to record.';

  @override
  String get bodyMeasurementAtLeastOneError =>
      'Enter at least one measurement or note before saving.';

  @override
  String get bodyMeasurementSavedMsg => 'Body measurements saved.';

  @override
  String get bodyMeasurementTrendMetricLabel => 'Metric to chart';

  @override
  String get bodyMeasurementChartEmpty =>
      'Log at least two dates for this metric to view its trend line.';

  @override
  String bodyMeasurementChartSingle(String value) {
    return 'Current entry: $value. Add another date to view the trend line.';
  }

  @override
  String get bodyMeasurementHistoryTitle => 'Chronological history';

  @override
  String get bodyMeasurementHistoryEmpty => 'No body measurements logged yet.';

  @override
  String get bodyMeasurementNotesLabel => 'Notes (optional)';

  @override
  String get bodyMeasurementDeleteTitle => 'Delete entry';

  @override
  String bodyMeasurementDeleteConfirm(String date) {
    return 'Delete the body measurement entry from $date?';
  }

  @override
  String get bodyMetricWeight => 'Weight';

  @override
  String get bodyMetricBodyFat => 'Body fat';

  @override
  String get bodyMetricWaist => 'Waist';

  @override
  String get bodyMetricChest => 'Chest';

  @override
  String get bodyMetricArmLeft => 'Left arm';

  @override
  String get bodyMetricArmRight => 'Right arm';

  @override
  String get bodyMetricThighLeft => 'Left thigh';

  @override
  String get bodyMetricThighRight => 'Right thigh';

  @override
  String get bodyMetricHip => 'Hip';

  @override
  String get bodyMetricNeck => 'Neck';

  @override
  String get bodyPhotoPrivacyNote =>
      'Your photos are stored exclusively inside FormLab\'s private internal directory (never in the public gallery or sent to servers/AI).';

  @override
  String get bodyPhotoAngleFront => 'Front';

  @override
  String get bodyPhotoAngleSide => 'Side';

  @override
  String get bodyPhotoAngleBack => 'Back';

  @override
  String get bodyPhotoTakeBtn => 'Take photo';

  @override
  String get bodyPhotoGalleryBtn => 'Gallery';

  @override
  String bodyPhotoEmptyAngle(String angle) {
    return 'No photos saved yet for the $angle angle.';
  }

  @override
  String get bodyPhotoCompareTitle => 'Side-by-side comparison';

  @override
  String get bodyPhotoDateALabel => 'Date A';

  @override
  String get bodyPhotoDateBLabel => 'Date B';

  @override
  String get bodyPhotoNeedTwoHint =>
      'Add one more photo at this angle to enable side-by-side comparison.';

  @override
  String bodyPhotoSavedListTitle(int count) {
    return 'Saved photos ($count)';
  }

  @override
  String get bodyPhotoSavedMsg => 'Photo saved to private storage.';

  @override
  String get bodyPhotoDeletedMsg => 'Photo removed from device.';

  @override
  String get bodyPhotoDeleteTitle => 'Delete private photo';

  @override
  String get bodyPhotoDeleteConfirm =>
      'This deletes both the database entry and the physical file on this device. Continue?';

  @override
  String get bodyPhotoPermissionError => 'Could not access camera or gallery.';

  @override
  String get settingsBackupImportExternalCsvBtn =>
      'Import from Hevy / Strong (CSV)';

  @override
  String get csvImportInvalidMsg =>
      'Could not recognize a valid Hevy or Strong CSV file.';

  @override
  String get csvImportPreviewTitle => 'Import preview';

  @override
  String csvImportSourceBadge(String source) {
    return 'Detected source: $source';
  }

  @override
  String csvImportStatSessions(int count) {
    return '$count sessions';
  }

  @override
  String csvImportStatSets(int count) {
    return '$count sets';
  }

  @override
  String csvImportStatMatched(int count) {
    return '$count matched';
  }

  @override
  String csvImportStatNew(int count) {
    return '$count new';
  }

  @override
  String csvImportDateRange(String range) {
    return 'Date range: $range';
  }

  @override
  String get csvImportWeightUnitTitle => 'CSV weight unit';

  @override
  String csvImportWeightUnitAutoHint(String unit) {
    return 'Automatically detected from the CSV header ($unit). You can override it if needed.';
  }

  @override
  String get csvImportWeightUnitManualHint =>
      'The CSV header does not specify a weight unit. Choose how weights should be imported.';

  @override
  String csvImportExercisesHeader(int count) {
    return 'Exercise mapping ($count)';
  }

  @override
  String get csvImportBadgeMatched => 'Matched';

  @override
  String get csvImportBadgeNewCustom => 'New custom';

  @override
  String csvImportLinkedTarget(String name) {
    return 'Linked to: $name';
  }

  @override
  String get csvImportWillCreateCustom =>
      'Will be created automatically as a custom exercise.';

  @override
  String get csvImportLinkBtn => 'Link';

  @override
  String get csvImportMakeCustomBtn => 'Create custom';

  @override
  String csvImportConfirmBtn(int count) {
    return 'Import $count sessions';
  }

  @override
  String csvImportSuccessMsg(int sessions, int sets) {
    return 'History imported: $sessions sessions ($sets sets).';
  }

  @override
  String csvImportSuccessWithSkippedMsg(int sessions, int sets, int skipped) {
    return 'Imported $sessions sessions ($sets sets). Skipped $skipped duplicates.';
  }

  @override
  String get presetProgramsTitle => 'Preset programs';

  @override
  String get presetProgramsSubtitle =>
      'Structured blocks with double progression, RIR targets, and automatic deload.';

  @override
  String get presetProgramsBtn => 'Preset programs';

  @override
  String get presetProgramsBtnSub => 'Full Body, Upper/Lower, PPL & Low-impact';

  @override
  String presetProgramActiveBadge(int current, int total, String name) {
    return 'Week $current of $total · $name';
  }

  @override
  String get presetProgramDeloadShort => 'Deload';

  @override
  String get presetProgramActiveTag => 'Active program';

  @override
  String presetProgramWeeksBadge(int weeks) {
    return '$weeks weeks';
  }

  @override
  String presetProgramDaysBadge(int days) {
    return '$days days/wk';
  }

  @override
  String get presetProgramDeloadBadge => 'Deload week';

  @override
  String get presetProgramLowImpactBadge => 'Low impact';

  @override
  String get presetProgramPreviewBtn => 'Preview & activate';

  @override
  String get presetProgramProgressionTitle => 'Progression structure';

  @override
  String get presetProgramJointSafeBanner =>
      'Your profile recommends joint protection. When previewing any program, we will offer to automatically adapt higher-impact exercises.';

  @override
  String get presetProgramJointSafeToggleTitle =>
      'Swap higher-impact exercises';

  @override
  String presetProgramJointSafeToggleSubProfile(int count) {
    return 'Recommended by your body profile or low-impact mode ($count adjustments).';
  }

  @override
  String presetProgramJointSafeToggleSubDefault(int count) {
    return 'Uses low-impact biomechanical equivalents ($count adaptable exercises).';
  }

  @override
  String presetProgramSwapsAppliedTitle(int count) {
    return 'Low-impact substitutions ($count)';
  }

  @override
  String presetProgramDaysHeader(int days) {
    return 'Weekly split ($days days)';
  }

  @override
  String presetProgramSetsRepsMeta(int sets, String reps, int rir, int rest) {
    return '$sets sets × $reps reps · RIR $rir · ${rest}s';
  }

  @override
  String get presetProgramSwappedChip => 'Adapted';

  @override
  String get presetProgramActivateBtn => 'Activate program';

  @override
  String get presetProgramActivatingBtn => 'Activating...';

  @override
  String presetProgramActivatedMsg(String name) {
    return 'Program \"$name\" activated: routine and mesocycle configured.';
  }

  @override
  String presetProgramActivatedWithSwapsMsg(String name, int swaps) {
    return 'Program \"$name\" activated with $swaps low-impact substitutions.';
  }

  @override
  String get weeklyAiTitle => 'Weekly AI Analysis';

  @override
  String get weeklyAiSubtitle =>
      'Interprets your 7-day volume, recovery, PRs, and plateaus.';

  @override
  String get weeklyAiNoKeyDesc =>
      'Configure your personal Gemini API Key in Settings to receive a structured weekly review from your local metrics (no photos or personal data sent).';

  @override
  String get weeklyAiOpenSettingsBtn => 'Open Settings → AI Coach';

  @override
  String get weeklyAiGenerateBtn => 'Generate weekly analysis';

  @override
  String get weeklyAiRefreshBtn => 'Refresh analysis';

  @override
  String get weeklyAiGeneratingBtn => 'Analyzing week...';

  @override
  String get weeklyAiPreviewDataBtn => 'View sent data';

  @override
  String get weeklyAiPreviewTitle => 'Data sent to Gemini';

  @override
  String get weeklyAiPreviewPrivacyNote =>
      'Only this anonymized training and recovery metrics summary is sent. Private photos, names, emails, personal notes, and API keys are never included.';

  @override
  String weeklyAiCachedMeta(String model, String date) {
    return 'Cached locally · $model · $date';
  }

  @override
  String get weeklyAiEmptyHint =>
      'Tap the button to analyze your last 7 days. Results are cached locally so reopening this tab uses zero tokens.';

  @override
  String get weeklyAiNoWorkoutsHint =>
      'No strength sessions logged in the last 7 days; the analysis will focus on recovery and a smooth restart.';

  @override
  String get weeklyAiBlock1Title => '1. Week summary';

  @override
  String get weeklyAiBlock2Title => '2. Watch items & plateaus';

  @override
  String get weeklyAiBlock3Title => '3. Suggested adjustments';

  @override
  String get weeklyAiBlock4Title => '4. Focus for next week';

  @override
  String weeklyAiErrorPrefix(String reason) {
    return 'Could not generate analysis: $reason';
  }

  @override
  String get weeklyAiAdvisoryNote =>
      'This analysis interprets your local metrics for informational guidance only; it does not edit your routines or substitute professional medical advice.';

  @override
  String get homeWidgetTitle => 'Today\'s Workout';

  @override
  String get homeWidgetRestDay => 'Rest day';

  @override
  String get homeWidgetReadyStatus => 'Ready';

  @override
  String get homeWidgetDoneTodayStatus => 'Done today';

  @override
  String get homeWidgetGoalMetStatus => 'Goal met';

  @override
  String get homeWidgetTrainCta => 'Train';
}
