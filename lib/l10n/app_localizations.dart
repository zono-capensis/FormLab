import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'FormLab'**
  String get appName;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get navWorkout;

  /// No description provided for @navMobility.
  ///
  /// In en, this message translates to:
  /// **'Mobility'**
  String get navMobility;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @commonAllFem.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAllFem;

  /// No description provided for @commonView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get commonView;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get commonOffline;

  /// No description provided for @commonCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get commonCopyLink;

  /// No description provided for @commonLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard'**
  String get commonLinkCopied;

  /// No description provided for @commonDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String commonDaysCount(int count);

  /// No description provided for @commonMinCount.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String commonMinCount(int count);

  /// No description provided for @commonApproxMin.
  ///
  /// In en, this message translates to:
  /// **'~{count} min'**
  String commonApproxMin(int count);

  /// No description provided for @commonSetsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sets'**
  String commonSetsCount(int count);

  /// No description provided for @commonExercisesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises'**
  String commonExercisesCount(int count);

  /// No description provided for @commonStepsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} steps'**
  String commonStepsCount(int count);

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'App theme'**
  String get settingsThemeTitle;

  /// No description provided for @settingsThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Defaults to System and persists locally on this device.'**
  String get settingsThemeSubtitle;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSection;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes immediately and persists locally on this device.'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get settingsLanguageSpanish;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsAiSection.
  ///
  /// In en, this message translates to:
  /// **'Artificial Intelligence (BYOK)'**
  String get settingsAiSection;

  /// No description provided for @settingsGeminiKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key'**
  String get settingsGeminiKeyTitle;

  /// No description provided for @settingsGeminiKeyConfigured.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get settingsGeminiKeyConfigured;

  /// No description provided for @settingsGeminiKeyOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get settingsGeminiKeyOfflineMode;

  /// No description provided for @settingsGeminiKeyDesc.
  ///
  /// In en, this message translates to:
  /// **'Optional (Bring Your Own Key). Stored only on your device for \"Ask AI Coach\". Without a key, FormLab runs 100% offline.'**
  String get settingsGeminiKeyDesc;

  /// No description provided for @settingsGeminiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Google AI Studio API Key'**
  String get settingsGeminiKeyLabel;

  /// No description provided for @settingsGeminiShowKey.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get settingsGeminiShowKey;

  /// No description provided for @settingsGeminiHideKey.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get settingsGeminiHideKey;

  /// No description provided for @settingsGeminiSaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get settingsGeminiSaveKey;

  /// No description provided for @settingsGeminiKeySavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key saved locally on this device.'**
  String get settingsGeminiKeySavedMsg;

  /// No description provided for @settingsGeminiKeyClearedMsg.
  ///
  /// In en, this message translates to:
  /// **'API Key removed. AI Coach will run in offline mode.'**
  String get settingsGeminiKeyClearedMsg;

  /// No description provided for @settingsMobilityReminderSection.
  ///
  /// In en, this message translates to:
  /// **'Mobility reminder'**
  String get settingsMobilityReminderSection;

  /// No description provided for @settingsMobilityReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily postural break'**
  String get settingsMobilityReminderTitle;

  /// No description provided for @settingsMobilityReminderActive.
  ///
  /// In en, this message translates to:
  /// **'Active preference: {time}'**
  String settingsMobilityReminderActive(String time);

  /// No description provided for @settingsMobilityReminderInactive.
  ///
  /// In en, this message translates to:
  /// **'Off · suggested time {time}'**
  String settingsMobilityReminderInactive(String time);

  /// No description provided for @settingsEcosystemSection.
  ///
  /// In en, this message translates to:
  /// **'Ecosystem (Macrolab & ChefLab)'**
  String get settingsEcosystemSection;

  /// No description provided for @settingsHealthConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Connect readiness'**
  String get settingsHealthConnectTitle;

  /// No description provided for @settingsHealthConnectOn.
  ///
  /// In en, this message translates to:
  /// **'Enabled · reads Sleep, RHR & HRV (opt-in permissions)'**
  String get settingsHealthConnectOn;

  /// No description provided for @settingsHealthConnectOff.
  ///
  /// In en, this message translates to:
  /// **'Enable to read Sleep, RHR & HRV from Android Health Connect'**
  String get settingsHealthConnectOff;

  /// No description provided for @settingsMacrolabDesc.
  ///
  /// In en, this message translates to:
  /// **'Export date, duration, volume, calories and readiness as JSON.'**
  String get settingsMacrolabDesc;

  /// No description provided for @settingsMacrolabExportBtn.
  ///
  /// In en, this message translates to:
  /// **'Export today\'s summary (JSON)'**
  String get settingsMacrolabExportBtn;

  /// No description provided for @settingsMacrolabDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s summary (Macrolab)'**
  String get settingsMacrolabDialogTitle;

  /// No description provided for @settingsMacrolabDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'Structured JSON ready to import or share with Macrolab:'**
  String get settingsMacrolabDialogDesc;

  /// No description provided for @settingsMacrolabCopyJson.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get settingsMacrolabCopyJson;

  /// No description provided for @settingsMacrolabCopiedMsg.
  ///
  /// In en, this message translates to:
  /// **'Today\'s JSON summary copied to clipboard.'**
  String get settingsMacrolabCopiedMsg;

  /// No description provided for @settingsChefLabDesc.
  ///
  /// In en, this message translates to:
  /// **'Post-workout Deep Link (cheflab://recipes) with fallback prompt copy.'**
  String get settingsChefLabDesc;

  /// No description provided for @settingsChefLabBtn.
  ///
  /// In en, this message translates to:
  /// **'Find post-workout meal in ChefLab'**
  String get settingsChefLabBtn;

  /// No description provided for @settingsStorageSection.
  ///
  /// In en, this message translates to:
  /// **'Local storage'**
  String get settingsStorageSection;

  /// No description provided for @settingsStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline-First SQLite'**
  String get settingsStorageTitle;

  /// No description provided for @settingsStorageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Database {dbName} · schema v{version} (preferences, check-ins, exercises, routines, sessions, cardio & mobility)'**
  String settingsStorageSubtitle(String dbName, int version);

  /// No description provided for @chefLabNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'ChefLab is not installed. Suggested prompt: \"{prompt}\"'**
  String chefLabNotInstalled(String prompt);

  /// No description provided for @chefLabCopyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Copy prompt'**
  String get chefLabCopyPrompt;

  /// No description provided for @chefLabPromptCopied.
  ///
  /// In en, this message translates to:
  /// **'Post-workout prompt copied to clipboard.'**
  String get chefLabPromptCopied;

  /// No description provided for @chefLabFallbackPromptTemplate.
  ///
  /// In en, this message translates to:
  /// **'High-protein post-workout recipe (~{kcal} kcal burned)'**
  String chefLabFallbackPromptTemplate(int kcal);

  /// No description provided for @todayEyebrow.
  ///
  /// In en, this message translates to:
  /// **'DAILY DASHBOARD'**
  String get todayEyebrow;

  /// No description provided for @todayHeadline.
  ///
  /// In en, this message translates to:
  /// **'Recovery and today\'s focus'**
  String get todayHeadline;

  /// No description provided for @todayQuickActionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Today\'s quick actions'**
  String get todayQuickActionsHeader;

  /// No description provided for @todayCardioRecommendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Light cardio recommended'**
  String get todayCardioRecommendedTitle;

  /// No description provided for @todayCardioRecommendedDesc.
  ///
  /// In en, this message translates to:
  /// **'Low readiness: prioritize Zone 2 treadmill walking and recovery.'**
  String get todayCardioRecommendedDesc;

  /// No description provided for @todayCardioRecommendedBtn.
  ///
  /// In en, this message translates to:
  /// **'Log light cardio'**
  String get todayCardioRecommendedBtn;

  /// No description provided for @todayConfigureRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your workout routine'**
  String get todayConfigureRoutineTitle;

  /// No description provided for @todayConfigureRoutineDesc.
  ///
  /// In en, this message translates to:
  /// **'Generate your first offline plan in under 30 seconds.'**
  String get todayConfigureRoutineDesc;

  /// No description provided for @todayRoutineSummary.
  ///
  /// In en, this message translates to:
  /// **'{exercises} exercises · ~{minutes} min'**
  String todayRoutineSummary(int exercises, int minutes);

  /// No description provided for @todayStartSessionBtn.
  ///
  /// In en, this message translates to:
  /// **'Start today\'s session'**
  String get todayStartSessionBtn;

  /// No description provided for @todayGenerateOfflineBtn.
  ///
  /// In en, this message translates to:
  /// **'Generate offline routine'**
  String get todayGenerateOfflineBtn;

  /// No description provided for @todayMobilitySummary.
  ///
  /// In en, this message translates to:
  /// **'Recommended micro-routine · {minutes} min · {steps} steps'**
  String todayMobilitySummary(int minutes, int steps);

  /// No description provided for @todayStartMobilityBtn.
  ///
  /// In en, this message translates to:
  /// **'Start postural break'**
  String get todayStartMobilityBtn;

  /// No description provided for @todayChefLabTitle.
  ///
  /// In en, this message translates to:
  /// **'Post-workout nutrition (ChefLab)'**
  String get todayChefLabTitle;

  /// No description provided for @todayChefLabDescActive.
  ///
  /// In en, this message translates to:
  /// **'Estimated {kcal} active kcal today · find high-protein recipes.'**
  String todayChefLabDescActive(int kcal);

  /// No description provided for @todayChefLabDescDefault.
  ///
  /// In en, this message translates to:
  /// **'Find high-protein meal ideas right after finishing your session.'**
  String get todayChefLabDescDefault;

  /// No description provided for @readinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Readiness Traffic Light'**
  String get readinessTitle;

  /// No description provided for @readinessPending.
  ///
  /// In en, this message translates to:
  /// **'Not logged'**
  String get readinessPending;

  /// No description provided for @readinessOptimalLabel.
  ///
  /// In en, this message translates to:
  /// **'Ready to push'**
  String get readinessOptimalLabel;

  /// No description provided for @readinessModerateLabel.
  ///
  /// In en, this message translates to:
  /// **'Maintenance mode'**
  String get readinessModerateLabel;

  /// No description provided for @readinessLowLabel.
  ///
  /// In en, this message translates to:
  /// **'Deload / Recovery'**
  String get readinessLowLabel;

  /// No description provided for @readinessLightOptimal.
  ///
  /// In en, this message translates to:
  /// **'Optimal'**
  String get readinessLightOptimal;

  /// No description provided for @readinessLightOptimalSub.
  ///
  /// In en, this message translates to:
  /// **'75–100 · Push'**
  String get readinessLightOptimalSub;

  /// No description provided for @readinessLightModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get readinessLightModerate;

  /// No description provided for @readinessLightModerateSub.
  ///
  /// In en, this message translates to:
  /// **'50–74 · Maintain'**
  String get readinessLightModerateSub;

  /// No description provided for @readinessLightLow.
  ///
  /// In en, this message translates to:
  /// **'Deload'**
  String get readinessLightLow;

  /// No description provided for @readinessLightLowSub.
  ///
  /// In en, this message translates to:
  /// **'<50 · Recover'**
  String get readinessLightLowSub;

  /// No description provided for @readinessPendingDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete your morning check-in to calculate your recovery score and adapt training volume and intensity.'**
  String get readinessPendingDesc;

  /// No description provided for @readinessOptimalRec.
  ///
  /// In en, this message translates to:
  /// **'Your recovery is in the optimal zone. Aim for progressive overload (+2.5% weight or +1 rep) in today\'s routine.'**
  String get readinessOptimalRec;

  /// No description provided for @readinessModerateRec.
  ///
  /// In en, this message translates to:
  /// **'Moderate recovery. Keep your working weights with clean form or drop 1 set on high-fatigue compounds.'**
  String get readinessModerateRec;

  /// No description provided for @readinessLowRec.
  ///
  /// In en, this message translates to:
  /// **'Accumulated fatigue or low sleep. Prioritize light Zone 2 treadmill cardio and a postural mobility micro-routine.'**
  String get readinessLowRec;

  /// No description provided for @checkinTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning check-in'**
  String get checkinTitle;

  /// No description provided for @checkinStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get checkinStatusCompleted;

  /// No description provided for @checkinStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get checkinStatusPending;

  /// No description provided for @checkinCompletedDesc.
  ///
  /// In en, this message translates to:
  /// **'Today\'s check-in saved ({quality}★ sleep quality). You can update it anytime.'**
  String checkinCompletedDesc(String quality);

  /// No description provided for @checkinPendingDesc.
  ///
  /// In en, this message translates to:
  /// **'Log sleep hours, quality, energy and stress in 10 seconds to calculate your readiness.'**
  String get checkinPendingDesc;

  /// No description provided for @checkinMetricSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get checkinMetricSleep;

  /// No description provided for @checkinMetricEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get checkinMetricEnergy;

  /// No description provided for @checkinMetricStress.
  ///
  /// In en, this message translates to:
  /// **'Stress'**
  String get checkinMetricStress;

  /// No description provided for @checkinUpdateBtn.
  ///
  /// In en, this message translates to:
  /// **'Update today\'s check-in'**
  String get checkinUpdateBtn;

  /// No description provided for @checkinStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Log daily check-in'**
  String get checkinStartBtn;

  /// No description provided for @checkinSleepHoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep hours'**
  String get checkinSleepHoursLabel;

  /// No description provided for @checkinSleepQualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep quality'**
  String get checkinSleepQualityLabel;

  /// No description provided for @checkinSleepQualityLow.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get checkinSleepQualityLow;

  /// No description provided for @checkinSleepQualityHigh.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get checkinSleepQualityHigh;

  /// No description provided for @checkinEnergyLabel.
  ///
  /// In en, this message translates to:
  /// **'Energy level'**
  String get checkinEnergyLabel;

  /// No description provided for @checkinEnergyLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get checkinEnergyLow;

  /// No description provided for @checkinEnergyHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get checkinEnergyHigh;

  /// No description provided for @checkinStressLabel.
  ///
  /// In en, this message translates to:
  /// **'Stress / fatigue level'**
  String get checkinStressLabel;

  /// No description provided for @checkinStressLow.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get checkinStressLow;

  /// No description provided for @checkinStressHigh.
  ///
  /// In en, this message translates to:
  /// **'Very high'**
  String get checkinStressHigh;

  /// No description provided for @checkinSoreMusclesLabel.
  ///
  /// In en, this message translates to:
  /// **'Sore muscles (optional)'**
  String get checkinSoreMusclesLabel;

  /// No description provided for @checkinNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get checkinNotesLabel;

  /// No description provided for @checkinNotesHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Broken sleep or long day at the PC'**
  String get checkinNotesHint;

  /// No description provided for @checkinSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save check-in'**
  String get checkinSaveBtn;

  /// No description provided for @soreNeckUpperBack.
  ///
  /// In en, this message translates to:
  /// **'Neck / Upper back'**
  String get soreNeckUpperBack;

  /// No description provided for @soreLowerBack.
  ///
  /// In en, this message translates to:
  /// **'Lower back'**
  String get soreLowerBack;

  /// No description provided for @soreChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get soreChest;

  /// No description provided for @soreShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get soreShoulders;

  /// No description provided for @soreQuads.
  ///
  /// In en, this message translates to:
  /// **'Quads'**
  String get soreQuads;

  /// No description provided for @soreHamstringsGlutes.
  ///
  /// In en, this message translates to:
  /// **'Hamstrings / Glutes'**
  String get soreHamstringsGlutes;

  /// No description provided for @soreArmsWrists.
  ///
  /// In en, this message translates to:
  /// **'Arms / Wrists'**
  String get soreArmsWrists;

  /// No description provided for @workoutEyebrow.
  ///
  /// In en, this message translates to:
  /// **'TRAINING'**
  String get workoutEyebrow;

  /// No description provided for @workoutHeadline.
  ///
  /// In en, this message translates to:
  /// **'Sessions, routines & cardio'**
  String get workoutHeadline;

  /// No description provided for @workoutFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Free workout'**
  String get workoutFreeTitle;

  /// No description provided for @workoutFreeSub.
  ///
  /// In en, this message translates to:
  /// **'Live session'**
  String get workoutFreeSub;

  /// No description provided for @workoutCardioTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Cardio'**
  String get workoutCardioTitle;

  /// No description provided for @workoutCardioSubDefault.
  ///
  /// In en, this message translates to:
  /// **'Treadmill / MET'**
  String get workoutCardioSubDefault;

  /// No description provided for @workoutCardioSubRecent.
  ///
  /// In en, this message translates to:
  /// **'{count} recent'**
  String workoutCardioSubRecent(int count);

  /// No description provided for @workoutGenerateTitle.
  ///
  /// In en, this message translates to:
  /// **'Generate routine'**
  String get workoutGenerateTitle;

  /// No description provided for @workoutGenerateSub.
  ///
  /// In en, this message translates to:
  /// **'Offline assistant'**
  String get workoutGenerateSub;

  /// No description provided for @workoutManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Create manual'**
  String get workoutManualTitle;

  /// No description provided for @workoutManualSub.
  ///
  /// In en, this message translates to:
  /// **'Custom plan'**
  String get workoutManualSub;

  /// No description provided for @workoutMyRoutinesHeader.
  ///
  /// In en, this message translates to:
  /// **'My Routines'**
  String get workoutMyRoutinesHeader;

  /// No description provided for @workoutEmptyRoutinesTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved routines yet'**
  String get workoutEmptyRoutinesTitle;

  /// No description provided for @workoutEmptyRoutinesDesc.
  ///
  /// In en, this message translates to:
  /// **'Generate a balanced offline plan in seconds based on your schedule and equipment, or build your own step by step.'**
  String get workoutEmptyRoutinesDesc;

  /// No description provided for @workoutGeneratePlanBtn.
  ///
  /// In en, this message translates to:
  /// **'Generate plan'**
  String get workoutGeneratePlanBtn;

  /// No description provided for @workoutManualShortBtn.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get workoutManualShortBtn;

  /// No description provided for @workoutBadgeGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get workoutBadgeGenerated;

  /// No description provided for @workoutBadgeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get workoutBadgeManual;

  /// No description provided for @workoutRoutineStats.
  ///
  /// In en, this message translates to:
  /// **'{exercises} exercises · {sets} weekly sets'**
  String workoutRoutineStats(int exercises, int sets);

  /// No description provided for @workoutRecentSessionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Recent sessions'**
  String get workoutRecentSessionsHeader;

  /// No description provided for @workoutRecentSessionMeta.
  ///
  /// In en, this message translates to:
  /// **'{sets} sets · {volume} · {minutes} min · {kcal} kcal'**
  String workoutRecentSessionMeta(
    int sets,
    String volume,
    int minutes,
    int kcal,
  );

  /// No description provided for @workoutCatalogHeader.
  ///
  /// In en, this message translates to:
  /// **'Technique & catalog'**
  String get workoutCatalogHeader;

  /// No description provided for @workoutCatalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercise catalog'**
  String get workoutCatalogTitle;

  /// No description provided for @workoutCatalogBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} exercises · Offline'**
  String workoutCatalogBadge(int count);

  /// No description provided for @workoutCatalogDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore posture guides, execution cues, common mistakes, fatigue levels and joint-friendly tags by muscle and equipment.'**
  String get workoutCatalogDesc;

  /// No description provided for @workoutCatalogExploreBtn.
  ///
  /// In en, this message translates to:
  /// **'Explore full catalog'**
  String get workoutCatalogExploreBtn;

  /// No description provided for @workoutRenameRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename routine'**
  String get workoutRenameRoutineTitle;

  /// No description provided for @workoutRoutineNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Routine name'**
  String get workoutRoutineNameLabel;

  /// No description provided for @workoutDeleteRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete routine'**
  String get workoutDeleteRoutineTitle;

  /// No description provided for @workoutDeleteRoutineConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String workoutDeleteRoutineConfirm(String name);

  /// No description provided for @workoutDeleteRoutineConfirmDetail.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? This action cannot be undone.'**
  String workoutDeleteRoutineConfirmDetail(String name);

  /// No description provided for @catalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercise by name...'**
  String get catalogSearchHint;

  /// No description provided for @catalogClearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get catalogClearSearchTooltip;

  /// No description provided for @catalogFilterMuscle.
  ///
  /// In en, this message translates to:
  /// **'Muscle'**
  String get catalogFilterMuscle;

  /// No description provided for @catalogFilterEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get catalogFilterEquipment;

  /// No description provided for @catalogResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String catalogResultsCount(int count);

  /// No description provided for @catalogClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get catalogClearFilters;

  /// No description provided for @catalogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No exercises match these filters'**
  String get catalogEmptyTitle;

  /// No description provided for @catalogEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Try another search term or reset active filters.'**
  String get catalogEmptyDesc;

  /// No description provided for @catalogShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get catalogShowAll;

  /// No description provided for @exerciseFatigueBadge.
  ///
  /// In en, this message translates to:
  /// **'Fatigue: {level}'**
  String exerciseFatigueBadge(String level);

  /// No description provided for @detailEyebrow.
  ///
  /// In en, this message translates to:
  /// **'POSTURE & TECHNIQUE GUIDE'**
  String get detailEyebrow;

  /// No description provided for @detailPostureCuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Posture cues'**
  String get detailPostureCuesTitle;

  /// No description provided for @detailCommonMistakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Common mistake to avoid'**
  String get detailCommonMistakeTitle;

  /// No description provided for @detailWatchVideoBtn.
  ///
  /// In en, this message translates to:
  /// **'Watch technique video'**
  String get detailWatchVideoBtn;

  /// No description provided for @detailVideoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Technique video'**
  String get detailVideoDialogTitle;

  /// No description provided for @detailVideoDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Open this link in your browser to watch the demonstration for {name}:'**
  String detailVideoDialogBody(String name);

  /// No description provided for @detailVisualBadge.
  ///
  /// In en, this message translates to:
  /// **'GIF/WebP Animation'**
  String get detailVisualBadge;

  /// No description provided for @detailPrimaryMusclePrefix.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get detailPrimaryMusclePrefix;

  /// No description provided for @pickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Add exercise from catalog'**
  String get pickerTitle;

  /// No description provided for @pickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercise...'**
  String get pickerSearchHint;

  /// No description provided for @pickerAlreadyInDay.
  ///
  /// In en, this message translates to:
  /// **'Already in this day'**
  String get pickerAlreadyInDay;

  /// No description provided for @pickerViewTechniqueTooltip.
  ///
  /// In en, this message translates to:
  /// **'View technique'**
  String get pickerViewTechniqueTooltip;

  /// No description provided for @routineDetailDaysHeader.
  ///
  /// In en, this message translates to:
  /// **'Training days'**
  String get routineDetailDaysHeader;

  /// No description provided for @routineDetailEmpty.
  ///
  /// In en, this message translates to:
  /// **'This routine has no configured exercises yet.'**
  String get routineDetailEmpty;

  /// No description provided for @routineDetailDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {index}: {name}'**
  String routineDetailDayLabel(int index, String name);

  /// No description provided for @routineDetailDayMeta.
  ///
  /// In en, this message translates to:
  /// **'{exercises} exercises · {sets} sets'**
  String routineDetailDayMeta(int exercises, int sets);

  /// No description provided for @routineDetailTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any exercise to open its visual posture and technique guide.'**
  String get routineDetailTapHint;

  /// No description provided for @routineDetailStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Start workout · {dayName}'**
  String routineDetailStartBtn(String dayName);

  /// No description provided for @routineDetailEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit routine'**
  String get routineDetailEditTooltip;

  /// No description provided for @routineDetailDaysPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} days/wk'**
  String routineDetailDaysPerWeek(int count);

  /// No description provided for @routineDetailComplementaryAdded.
  ///
  /// In en, this message translates to:
  /// **'{exercise} added to {dayName}.'**
  String routineDetailComplementaryAdded(String exercise, String dayName);

  /// No description provided for @routineExerciseRest.
  ///
  /// In en, this message translates to:
  /// **'Rest {time}'**
  String routineExerciseRest(String time);

  /// No description provided for @generatorTitleConfig.
  ///
  /// In en, this message translates to:
  /// **'Generate offline routine'**
  String get generatorTitleConfig;

  /// No description provided for @generatorTitlePreview.
  ///
  /// In en, this message translates to:
  /// **'Routine preview'**
  String get generatorTitlePreview;

  /// No description provided for @generatorBackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back to setup'**
  String get generatorBackTooltip;

  /// No description provided for @generatorStep1Badge.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2 · 100% offline engine'**
  String get generatorStep1Badge;

  /// No description provided for @generatorStep2Badge.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2 · Review and save your plan'**
  String get generatorStep2Badge;

  /// No description provided for @generatorDaysQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many days per week do you train?'**
  String get generatorDaysQuestion;

  /// No description provided for @generatorSplitFullBody.
  ///
  /// In en, this message translates to:
  /// **'Auto split: Full Body'**
  String get generatorSplitFullBody;

  /// No description provided for @generatorSplitUpperLower.
  ///
  /// In en, this message translates to:
  /// **'Auto split: Upper / Lower'**
  String get generatorSplitUpperLower;

  /// No description provided for @generatorSplitPpl.
  ///
  /// In en, this message translates to:
  /// **'Auto split: Push / Pull / Legs + Upper / Lower'**
  String get generatorSplitPpl;

  /// No description provided for @generatorTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Available time per session'**
  String get generatorTimeTitle;

  /// No description provided for @generatorTimeDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically scales exercise count and working sets.'**
  String get generatorTimeDesc;

  /// No description provided for @generatorGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Main goal'**
  String get generatorGoalTitle;

  /// No description provided for @generatorGoalDesc.
  ///
  /// In en, this message translates to:
  /// **'Sets target rep ranges and rest intervals.'**
  String get generatorGoalDesc;

  /// No description provided for @generatorEquipmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Available equipment'**
  String get generatorEquipmentTitle;

  /// No description provided for @generatorEquipmentDesc.
  ///
  /// In en, this message translates to:
  /// **'Select one or more equipment options for your training space.'**
  String get generatorEquipmentDesc;

  /// No description provided for @generatorPreviewBtn.
  ///
  /// In en, this message translates to:
  /// **'Generate preview'**
  String get generatorPreviewBtn;

  /// No description provided for @generatorVariantBtn.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get generatorVariantBtn;

  /// No description provided for @generatorSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save routine'**
  String get generatorSaveBtn;

  /// No description provided for @builderTitleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create manual routine'**
  String get builderTitleCreate;

  /// No description provided for @builderTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit routine'**
  String get builderTitleEdit;

  /// No description provided for @builderNameHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Custom Upper / Lower'**
  String get builderNameHint;

  /// No description provided for @builderDescLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get builderDescLabel;

  /// No description provided for @builderDescHint.
  ///
  /// In en, this message translates to:
  /// **'Notes or focus of the routine'**
  String get builderDescHint;

  /// No description provided for @builderGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get builderGoalLabel;

  /// No description provided for @builderDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated duration'**
  String get builderDurationLabel;

  /// No description provided for @builderDaysHeader.
  ///
  /// In en, this message translates to:
  /// **'Days ({count})'**
  String builderDaysHeader(int count);

  /// No description provided for @builderAddDay.
  ///
  /// In en, this message translates to:
  /// **'Add day'**
  String get builderAddDay;

  /// No description provided for @builderDayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Day name (e.g. Upper A, Lower B)'**
  String get builderDayNameLabel;

  /// No description provided for @builderDeleteDayTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove this day'**
  String get builderDeleteDayTooltip;

  /// No description provided for @builderDayExercisesHeader.
  ///
  /// In en, this message translates to:
  /// **'Day exercises'**
  String get builderDayExercisesHeader;

  /// No description provided for @builderReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get builderReorderHint;

  /// No description provided for @builderEmptyDayTitle.
  ///
  /// In en, this message translates to:
  /// **'No exercises in this day yet'**
  String get builderEmptyDayTitle;

  /// No description provided for @builderEmptyDayDesc.
  ///
  /// In en, this message translates to:
  /// **'Add exercises from the catalog to configure sets, reps and rest.'**
  String get builderEmptyDayDesc;

  /// No description provided for @builderAddFromCatalogBtn.
  ///
  /// In en, this message translates to:
  /// **'Add exercise from catalog'**
  String get builderAddFromCatalogBtn;

  /// No description provided for @builderSaveChangesBtn.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get builderSaveChangesBtn;

  /// No description provided for @builderValidationNoName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for your routine.'**
  String get builderValidationNoName;

  /// No description provided for @builderValidationNoExercises.
  ///
  /// In en, this message translates to:
  /// **'Add at least one exercise from the catalog before saving.'**
  String get builderValidationNoExercises;

  /// No description provided for @builderEditSetsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Adjust sets and reps'**
  String get builderEditSetsTooltip;

  /// No description provided for @builderRemoveExerciseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove exercise'**
  String get builderRemoveExerciseTooltip;

  /// No description provided for @builderPrescriptionSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get builderPrescriptionSets;

  /// No description provided for @builderPrescriptionRepsLabel.
  ///
  /// In en, this message translates to:
  /// **'Target reps (e.g. 8-12 or 10)'**
  String get builderPrescriptionRepsLabel;

  /// No description provided for @builderPrescriptionRestLabel.
  ///
  /// In en, this message translates to:
  /// **'Rest (seconds)'**
  String get builderPrescriptionRestLabel;

  /// No description provided for @builderPrescriptionApply.
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get builderPrescriptionApply;

  /// No description provided for @activeWorkoutCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close session'**
  String get activeWorkoutCloseTooltip;

  /// No description provided for @activeWorkoutFinishBtn.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get activeWorkoutFinishBtn;

  /// No description provided for @activeWorkoutFreeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Free session ready to start'**
  String get activeWorkoutFreeEmptyTitle;

  /// No description provided for @activeWorkoutFreeEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Add exercises from the catalog to log sets, view ghost history and activate the rest timer.'**
  String get activeWorkoutFreeEmptyDesc;

  /// No description provided for @activeWorkoutAddExerciseBtn.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get activeWorkoutAddExerciseBtn;

  /// No description provided for @activeWorkoutCoachBtn.
  ///
  /// In en, this message translates to:
  /// **'AI Coach'**
  String get activeWorkoutCoachBtn;

  /// No description provided for @activeWorkoutAskCoachTooltip.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Coach'**
  String get activeWorkoutAskCoachTooltip;

  /// No description provided for @activeWorkoutNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Session notes (optional)'**
  String get activeWorkoutNotesLabel;

  /// No description provided for @activeWorkoutNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Feelings, energy or adjustments for next time'**
  String get activeWorkoutNotesHint;

  /// No description provided for @activeWorkoutNoSetsWarning.
  ///
  /// In en, this message translates to:
  /// **'Mark at least one set as completed before finishing.'**
  String get activeWorkoutNoSetsWarning;

  /// No description provided for @activeWorkoutRestDoneMsg.
  ///
  /// In en, this message translates to:
  /// **'Rest complete · Ready for your next set!'**
  String get activeWorkoutRestDoneMsg;

  /// No description provided for @activeWorkoutExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave session?'**
  String get activeWorkoutExitTitle;

  /// No description provided for @activeWorkoutExitBody.
  ///
  /// In en, this message translates to:
  /// **'You have logged sets in this session. Leaving now without finishing will discard your current progress.'**
  String get activeWorkoutExitBody;

  /// No description provided for @activeWorkoutKeepTraining.
  ///
  /// In en, this message translates to:
  /// **'Keep training'**
  String get activeWorkoutKeepTraining;

  /// No description provided for @activeWorkoutDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard session'**
  String get activeWorkoutDiscard;

  /// No description provided for @activeWorkoutTargetMeta.
  ///
  /// In en, this message translates to:
  /// **'Target: {reps} reps · Rest {seconds}s'**
  String activeWorkoutTargetMeta(String reps, int seconds);

  /// No description provided for @activeWorkoutSwapBtn.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get activeWorkoutSwapBtn;

  /// No description provided for @activeWorkoutTechniqueTooltip.
  ///
  /// In en, this message translates to:
  /// **'View posture and technique'**
  String get activeWorkoutTechniqueTooltip;

  /// No description provided for @activeWorkoutColHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get activeWorkoutColHistory;

  /// No description provided for @activeWorkoutColWeight.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get activeWorkoutColWeight;

  /// No description provided for @activeWorkoutColReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get activeWorkoutColReps;

  /// No description provided for @activeWorkoutGhostPrefix.
  ///
  /// In en, this message translates to:
  /// **'Last: {weight} kg × {reps}'**
  String activeWorkoutGhostPrefix(String weight, int reps);

  /// No description provided for @activeWorkoutAddSetBtn.
  ///
  /// In en, this message translates to:
  /// **'Add set'**
  String get activeWorkoutAddSetBtn;

  /// No description provided for @activeWorkoutCompleteSetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Complete set'**
  String get activeWorkoutCompleteSetTooltip;

  /// No description provided for @activeWorkoutUncheckSetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Unmark set'**
  String get activeWorkoutUncheckSetTooltip;

  /// No description provided for @activeWorkoutSwappedToday.
  ///
  /// In en, this message translates to:
  /// **'Swapped to {name} for today only.'**
  String activeWorkoutSwappedToday(String name);

  /// No description provided for @activeWorkoutSwappedRoutine.
  ///
  /// In en, this message translates to:
  /// **'Swapped to {name} and updated in the routine.'**
  String activeWorkoutSwappedRoutine(String name);

  /// No description provided for @activeWorkoutComplementaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Complementary finishers for your session'**
  String get activeWorkoutComplementaryTitle;

  /// No description provided for @activeWorkoutExerciseAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added to session.'**
  String activeWorkoutExerciseAdded(String name);

  /// No description provided for @activeWorkoutSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Workout saved!'**
  String get activeWorkoutSummaryTitle;

  /// No description provided for @activeWorkoutSummaryDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get activeWorkoutSummaryDuration;

  /// No description provided for @activeWorkoutSummarySets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get activeWorkoutSummarySets;

  /// No description provided for @activeWorkoutSummaryVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get activeWorkoutSummaryVolume;

  /// No description provided for @activeWorkoutSummaryCalories.
  ///
  /// In en, this message translates to:
  /// **'Est. calories'**
  String get activeWorkoutSummaryCalories;

  /// No description provided for @restTimerActive.
  ///
  /// In en, this message translates to:
  /// **'Rest active'**
  String get restTimerActive;

  /// No description provided for @restTimerSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get restTimerSkip;

  /// No description provided for @cardioTitle.
  ///
  /// In en, this message translates to:
  /// **'Cardio & treadmill'**
  String get cardioTitle;

  /// No description provided for @cardioFormHeader.
  ///
  /// In en, this message translates to:
  /// **'Log cardio session'**
  String get cardioFormHeader;

  /// No description provided for @cardioDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get cardioDurationLabel;

  /// No description provided for @cardioSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed (km/h)'**
  String get cardioSpeedLabel;

  /// No description provided for @cardioInclineLabel.
  ///
  /// In en, this message translates to:
  /// **'Incline (%)'**
  String get cardioInclineLabel;

  /// No description provided for @cardioDistanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance (km, opt.)'**
  String get cardioDistanceLabel;

  /// No description provided for @cardioStepsLabel.
  ///
  /// In en, this message translates to:
  /// **'Steps (opt.)'**
  String get cardioStepsLabel;

  /// No description provided for @cardioCaloriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated calories (kcal)'**
  String get cardioCaloriesLabel;

  /// No description provided for @cardioCaloriesManual.
  ///
  /// In en, this message translates to:
  /// **'Manually edited'**
  String get cardioCaloriesManual;

  /// No description provided for @cardioCaloriesAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-estimated via MET formula'**
  String get cardioCaloriesAuto;

  /// No description provided for @cardioRecalculate.
  ///
  /// In en, this message translates to:
  /// **'Recalculate'**
  String get cardioRecalculate;

  /// No description provided for @cardioNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get cardioNotesLabel;

  /// No description provided for @cardioNotesHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Post-leg Zone 2 walk'**
  String get cardioNotesHint;

  /// No description provided for @cardioSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save cardio session'**
  String get cardioSaveBtn;

  /// No description provided for @cardioInvalidDuration.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid duration in minutes.'**
  String get cardioInvalidDuration;

  /// No description provided for @cardioSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'{type} session saved ({kcal} est. kcal).'**
  String cardioSavedMsg(String type, int kcal);

  /// No description provided for @cardioRecentHeader.
  ///
  /// In en, this message translates to:
  /// **'Recent sessions'**
  String get cardioRecentHeader;

  /// No description provided for @cardioEmptyHistory.
  ///
  /// In en, this message translates to:
  /// **'No cardio sessions logged yet. Save your first walk or treadmill session above.'**
  String get cardioEmptyHistory;

  /// No description provided for @cardioDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete session'**
  String get cardioDeleteTooltip;

  /// No description provided for @cardioInclineTag.
  ///
  /// In en, this message translates to:
  /// **'{value}% incl.'**
  String cardioInclineTag(String value);

  /// No description provided for @cardioStepsTag.
  ///
  /// In en, this message translates to:
  /// **'{steps} steps'**
  String cardioStepsTag(int steps);

  /// No description provided for @swapEyebrow.
  ///
  /// In en, this message translates to:
  /// **'LIVE SWAP · OFFLINE'**
  String get swapEyebrow;

  /// No description provided for @swapTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap {name}'**
  String swapTitle(String name);

  /// No description provided for @swapTodayOnly.
  ///
  /// In en, this message translates to:
  /// **'Today only'**
  String get swapTodayOnly;

  /// No description provided for @swapUpdateRoutine.
  ///
  /// In en, this message translates to:
  /// **'Update routine'**
  String get swapUpdateRoutine;

  /// No description provided for @swapNoAlternatives.
  ///
  /// In en, this message translates to:
  /// **'No additional alternatives found for that criterion.'**
  String get swapNoAlternatives;

  /// No description provided for @swapAskWhy.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get swapAskWhy;

  /// No description provided for @swapUseReplacement.
  ///
  /// In en, this message translates to:
  /// **'Use swap'**
  String get swapUseReplacement;

  /// No description provided for @complementaryDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested complementary exercises'**
  String get complementaryDefaultTitle;

  /// No description provided for @complementaryBadge.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get complementaryBadge;

  /// No description provided for @coachSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Coach · {session}'**
  String coachSheetTitle(String session);

  /// No description provided for @coachSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini BYOK with automatic offline fallback'**
  String get coachSheetSubtitle;

  /// No description provided for @coachQuickPromptsLabel.
  ///
  /// In en, this message translates to:
  /// **'Quick prompts'**
  String get coachQuickPromptsLabel;

  /// No description provided for @coachQuickPrompt1.
  ///
  /// In en, this message translates to:
  /// **'I only have 30 min today and my lower back feels tight'**
  String get coachQuickPrompt1;

  /// No description provided for @coachQuickPrompt2.
  ///
  /// In en, this message translates to:
  /// **'I feel fatigued today, how should I adapt the session?'**
  String get coachQuickPrompt2;

  /// No description provided for @coachQuickPrompt3.
  ///
  /// In en, this message translates to:
  /// **'My wrist hurts a bit, what should I swap?'**
  String get coachQuickPrompt3;

  /// No description provided for @coachInputLabel.
  ///
  /// In en, this message translates to:
  /// **'How do you feel or what do you need to adjust today?'**
  String get coachInputLabel;

  /// No description provided for @coachInputHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Only 30 min today and lower back feels sore'**
  String get coachInputHint;

  /// No description provided for @coachSubmitBtn.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Coach'**
  String get coachSubmitBtn;

  /// No description provided for @coachSubmittingBtn.
  ///
  /// In en, this message translates to:
  /// **'Consulting...'**
  String get coachSubmittingBtn;

  /// No description provided for @mobilityEyebrow.
  ///
  /// In en, this message translates to:
  /// **'POSTURAL MOBILITY'**
  String get mobilityEyebrow;

  /// No description provided for @mobilityHeadline.
  ///
  /// In en, this message translates to:
  /// **'Guided micro-routines (5–8 min)'**
  String get mobilityHeadline;

  /// No description provided for @mobilityWeeklyBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} this wk'**
  String mobilityWeeklyBadge(int count);

  /// No description provided for @mobilityReminderCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily break reminder'**
  String get mobilityReminderCardTitle;

  /// No description provided for @mobilityReminderScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled at {time} (tap to change)'**
  String mobilityReminderScheduled(String time);

  /// No description provided for @mobilityReminderOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional · tap to choose time ({time})'**
  String mobilityReminderOptional(String time);

  /// No description provided for @mobilityEmptyCategory.
  ///
  /// In en, this message translates to:
  /// **'No micro-routines in this category yet.'**
  String get mobilityEmptyCategory;

  /// No description provided for @mobilityStartGuidedBtn.
  ///
  /// In en, this message translates to:
  /// **'Start guided session'**
  String get mobilityStartGuidedBtn;

  /// No description provided for @mobilityPlayerNoSteps.
  ///
  /// In en, this message translates to:
  /// **'This micro-routine has no configured steps.'**
  String get mobilityPlayerNoSteps;

  /// No description provided for @mobilityPlayerPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get mobilityPlayerPaused;

  /// No description provided for @mobilityPlayerRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get mobilityPlayerRunning;

  /// No description provided for @mobilityPlayerRightSide.
  ///
  /// In en, this message translates to:
  /// **'Right side · second half'**
  String get mobilityPlayerRightSide;

  /// No description provided for @mobilityPlayerLeftSide.
  ///
  /// In en, this message translates to:
  /// **'Left side · switch halfway'**
  String get mobilityPlayerLeftSide;

  /// No description provided for @mobilityPlayerNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String mobilityPlayerNextLabel(String title);

  /// No description provided for @mobilityPlayerPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get mobilityPlayerPrev;

  /// No description provided for @mobilityPlayerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get mobilityPlayerPause;

  /// No description provided for @mobilityPlayerResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get mobilityPlayerResume;

  /// No description provided for @mobilityPlayerNextTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get mobilityPlayerNextTooltip;

  /// No description provided for @mobilityPlayerFinishTooltip.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get mobilityPlayerFinishTooltip;

  /// No description provided for @mobilityPlayerDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Break completed!'**
  String get mobilityPlayerDoneTitle;

  /// No description provided for @mobilityPlayerDoneBody.
  ///
  /// In en, this message translates to:
  /// **'You completed \"{name}\" ({steps} steps · {duration}). Logged to your local history.'**
  String mobilityPlayerDoneBody(String name, int steps, String duration);

  /// No description provided for @progressEyebrow.
  ///
  /// In en, this message translates to:
  /// **'ANALYTICS'**
  String get progressEyebrow;

  /// No description provided for @progressHeadline.
  ///
  /// In en, this message translates to:
  /// **'Volume, 1RM & recovery'**
  String get progressHeadline;

  /// No description provided for @progressRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh analytics'**
  String get progressRefreshTooltip;

  /// No description provided for @progressRange7d.
  ///
  /// In en, this message translates to:
  /// **'7D'**
  String get progressRange7d;

  /// No description provided for @progressRange30d.
  ///
  /// In en, this message translates to:
  /// **'30D'**
  String get progressRange30d;

  /// No description provided for @progressRange90d.
  ///
  /// In en, this message translates to:
  /// **'90D'**
  String get progressRange90d;

  /// No description provided for @progressRangeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get progressRangeAll;

  /// No description provided for @progressKpiWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get progressKpiWorkouts;

  /// No description provided for @progressKpiVolume.
  ///
  /// In en, this message translates to:
  /// **'Total volume'**
  String get progressKpiVolume;

  /// No description provided for @progressKpiCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get progressKpiCardio;

  /// No description provided for @progressKpiStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get progressKpiStreak;

  /// No description provided for @progressStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{days} d'**
  String progressStreakDays(int days);

  /// No description provided for @progressConsistencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistency (7D / 30D)'**
  String get progressConsistencyTitle;

  /// No description provided for @progressConsistencyStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength: {d7} / {d30}'**
  String progressConsistencyStrength(int d7, int d30);

  /// No description provided for @progressConsistencyCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio: {d7}m / {d30}m'**
  String progressConsistencyCardio(int d7, int d30);

  /// No description provided for @progressConsistencyMobility.
  ///
  /// In en, this message translates to:
  /// **'Mobility: {d7}m / {d30}m'**
  String progressConsistencyMobility(int d7, int d30);

  /// No description provided for @progressConsistencyCheckins.
  ///
  /// In en, this message translates to:
  /// **'Check-ins: {d7} / {d30}'**
  String progressConsistencyCheckins(int d7, int d30);

  /// No description provided for @progressWeeklyVolumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly volume'**
  String get progressWeeklyVolumeTitle;

  /// No description provided for @progressWeeklyVolumePeak.
  ///
  /// In en, this message translates to:
  /// **'Peak {value} kg'**
  String progressWeeklyVolumePeak(String value);

  /// No description provided for @progressWeeklyVolumeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly sum of weight × reps in completed sessions.'**
  String get progressWeeklyVolumeSubtitle;

  /// No description provided for @progressWeeklyVolumeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log your first strength session to see your weekly volume trend.'**
  String get progressWeeklyVolumeEmpty;

  /// No description provided for @progressMuscleTitle.
  ///
  /// In en, this message translates to:
  /// **'Muscle group distribution'**
  String get progressMuscleTitle;

  /// No description provided for @progressMuscleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Effective sets and accumulated volume by primary muscle.'**
  String get progressMuscleSubtitle;

  /// No description provided for @progressMuscleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Complete sets in a session to see the balance across muscle groups.'**
  String get progressMuscleEmpty;

  /// No description provided for @progressMuscleRowMeta.
  ///
  /// In en, this message translates to:
  /// **'{sets} sets · {volume} kg'**
  String progressMuscleRowMeta(int sets, String volume);

  /// No description provided for @progressExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercise progression'**
  String get progressExerciseTitle;

  /// No description provided for @progressExercisePrBadge.
  ///
  /// In en, this message translates to:
  /// **'PR {value}'**
  String progressExercisePrBadge(String value);

  /// No description provided for @progressExerciseLabel.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get progressExerciseLabel;

  /// No description provided for @progressExercisePrDetail.
  ///
  /// In en, this message translates to:
  /// **'Current PR: {weight} × {reps} · Est. 1RM {oneRm}'**
  String progressExercisePrDetail(String weight, int reps, String oneRm);

  /// No description provided for @progressMetric1Rm.
  ///
  /// In en, this message translates to:
  /// **'Est. 1RM (Epley)'**
  String get progressMetric1Rm;

  /// No description provided for @progressMetricMaxWeight.
  ///
  /// In en, this message translates to:
  /// **'Max weight'**
  String get progressMetricMaxWeight;

  /// No description provided for @progressExerciseEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log 2 sessions of this exercise to see your progress curve.'**
  String get progressExerciseEmpty;

  /// No description provided for @progressExerciseSingle.
  ///
  /// In en, this message translates to:
  /// **'You have 1 logged session ({weight}). Log a second session to see your progress curve.'**
  String progressExerciseSingle(String weight);

  /// No description provided for @progressSleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep & Readiness vs. Performance'**
  String get progressSleepTitle;

  /// No description provided for @progressSleepAvgBadge.
  ///
  /// In en, this message translates to:
  /// **'{hours} h avg.'**
  String progressSleepAvgBadge(String hours);

  /// No description provided for @progressSleepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Average volume lifted on days matched with your morning check-in.'**
  String get progressSleepSubtitle;

  /// No description provided for @progressSleepByReadiness.
  ///
  /// In en, this message translates to:
  /// **'By Readiness'**
  String get progressSleepByReadiness;

  /// No description provided for @progressSleepByHours.
  ///
  /// In en, this message translates to:
  /// **'By sleep hours'**
  String get progressSleepByHours;

  /// No description provided for @progressSleepEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log your morning check-in on the Today tab on workout days to see how rest impacts volume lifted.'**
  String get progressSleepEmpty;

  /// No description provided for @progressSleepRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep {range}'**
  String progressSleepRangeLabel(String range);

  /// No description provided for @progressSleepPerSession.
  ///
  /// In en, this message translates to:
  /// **'{volume} kg/sess. ({count})'**
  String progressSleepPerSession(String volume, int count);

  /// No description provided for @progressSleepNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions'**
  String get progressSleepNoSessions;

  /// No description provided for @muscleChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get muscleChest;

  /// No description provided for @muscleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get muscleBack;

  /// No description provided for @muscleShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get muscleShoulders;

  /// No description provided for @muscleQuads.
  ///
  /// In en, this message translates to:
  /// **'Quads'**
  String get muscleQuads;

  /// No description provided for @muscleHamstringsGlutes.
  ///
  /// In en, this message translates to:
  /// **'Hamstrings / Glutes'**
  String get muscleHamstringsGlutes;

  /// No description provided for @muscleBiceps.
  ///
  /// In en, this message translates to:
  /// **'Biceps'**
  String get muscleBiceps;

  /// No description provided for @muscleTriceps.
  ///
  /// In en, this message translates to:
  /// **'Triceps'**
  String get muscleTriceps;

  /// No description provided for @muscleCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get muscleCore;

  /// No description provided for @patternHorizontalPush.
  ///
  /// In en, this message translates to:
  /// **'Horizontal push'**
  String get patternHorizontalPush;

  /// No description provided for @patternVerticalPush.
  ///
  /// In en, this message translates to:
  /// **'Vertical push'**
  String get patternVerticalPush;

  /// No description provided for @patternHorizontalPull.
  ///
  /// In en, this message translates to:
  /// **'Horizontal pull'**
  String get patternHorizontalPull;

  /// No description provided for @patternVerticalPull.
  ///
  /// In en, this message translates to:
  /// **'Vertical pull'**
  String get patternVerticalPull;

  /// No description provided for @patternKneeDominant.
  ///
  /// In en, this message translates to:
  /// **'Knee dominant'**
  String get patternKneeDominant;

  /// No description provided for @patternHipHinge.
  ///
  /// In en, this message translates to:
  /// **'Hip hinge'**
  String get patternHipHinge;

  /// No description provided for @patternCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get patternCore;

  /// No description provided for @patternIsolation.
  ///
  /// In en, this message translates to:
  /// **'Isolation'**
  String get patternIsolation;

  /// No description provided for @equipBarbell.
  ///
  /// In en, this message translates to:
  /// **'Barbell'**
  String get equipBarbell;

  /// No description provided for @equipDumbbells.
  ///
  /// In en, this message translates to:
  /// **'Dumbbells'**
  String get equipDumbbells;

  /// No description provided for @equipCable.
  ///
  /// In en, this message translates to:
  /// **'Cable'**
  String get equipCable;

  /// No description provided for @equipMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get equipMachine;

  /// No description provided for @equipBodyweight.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight'**
  String get equipBodyweight;

  /// No description provided for @equipBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get equipBand;

  /// No description provided for @equipFullGym.
  ///
  /// In en, this message translates to:
  /// **'Full gym'**
  String get equipFullGym;

  /// No description provided for @fatigueLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get fatigueLow;

  /// No description provided for @fatigueMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get fatigueMedium;

  /// No description provided for @fatigueHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get fatigueHigh;

  /// No description provided for @jointLowBackSafe.
  ///
  /// In en, this message translates to:
  /// **'Lower-back safe'**
  String get jointLowBackSafe;

  /// No description provided for @jointWristFriendly.
  ///
  /// In en, this message translates to:
  /// **'Wrist-friendly'**
  String get jointWristFriendly;

  /// No description provided for @jointKneeFriendly.
  ///
  /// In en, this message translates to:
  /// **'Knee-friendly'**
  String get jointKneeFriendly;

  /// No description provided for @jointShoulderFriendly.
  ///
  /// In en, this message translates to:
  /// **'Shoulder-friendly'**
  String get jointShoulderFriendly;

  /// No description provided for @jointElbowFriendly.
  ///
  /// In en, this message translates to:
  /// **'Elbow-friendly'**
  String get jointElbowFriendly;

  /// No description provided for @goalRecomposition.
  ///
  /// In en, this message translates to:
  /// **'Recomposition'**
  String get goalRecomposition;

  /// No description provided for @goalStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get goalStrength;

  /// No description provided for @goalHypertrophy.
  ///
  /// In en, this message translates to:
  /// **'Hypertrophy'**
  String get goalHypertrophy;

  /// No description provided for @goalEndurance.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get goalEndurance;

  /// No description provided for @cardioTreadmill.
  ///
  /// In en, this message translates to:
  /// **'Treadmill'**
  String get cardioTreadmill;

  /// No description provided for @cardioWalk.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get cardioWalk;

  /// No description provided for @cardioBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get cardioBike;

  /// No description provided for @cardioElliptical.
  ///
  /// In en, this message translates to:
  /// **'Elliptical'**
  String get cardioElliptical;

  /// No description provided for @cardioOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cardioOther;

  /// No description provided for @swapReasonNoEquip.
  ///
  /// In en, this message translates to:
  /// **'No equipment'**
  String get swapReasonNoEquip;

  /// No description provided for @swapReasonNoEquipDesc.
  ///
  /// In en, this message translates to:
  /// **'Equipment busy or unavailable'**
  String get swapReasonNoEquipDesc;

  /// No description provided for @swapReasonLowerFatigue.
  ///
  /// In en, this message translates to:
  /// **'Lower fatigue'**
  String get swapReasonLowerFatigue;

  /// No description provided for @swapReasonLowerFatigueDesc.
  ///
  /// In en, this message translates to:
  /// **'Accumulated fatigue or low energy today'**
  String get swapReasonLowerFatigueDesc;

  /// No description provided for @swapReasonLowBack.
  ///
  /// In en, this message translates to:
  /// **'Protect lower back'**
  String get swapReasonLowBack;

  /// No description provided for @swapReasonLowBackDesc.
  ///
  /// In en, this message translates to:
  /// **'Lower-back friendly alternatives'**
  String get swapReasonLowBackDesc;

  /// No description provided for @swapReasonWrists.
  ///
  /// In en, this message translates to:
  /// **'Protect wrists'**
  String get swapReasonWrists;

  /// No description provided for @swapReasonWristsDesc.
  ///
  /// In en, this message translates to:
  /// **'Lower joint stress on wrists'**
  String get swapReasonWristsDesc;

  /// No description provided for @swapReasonKnees.
  ///
  /// In en, this message translates to:
  /// **'Protect knees'**
  String get swapReasonKnees;

  /// No description provided for @swapReasonKneesDesc.
  ///
  /// In en, this message translates to:
  /// **'Lower load or impact on knees'**
  String get swapReasonKneesDesc;

  /// No description provided for @mobilityCatNeckBack.
  ///
  /// In en, this message translates to:
  /// **'Neck & back'**
  String get mobilityCatNeckBack;

  /// No description provided for @mobilityCatHips.
  ///
  /// In en, this message translates to:
  /// **'Hips'**
  String get mobilityCatHips;

  /// No description provided for @mobilityCatWrists.
  ///
  /// In en, this message translates to:
  /// **'Wrists'**
  String get mobilityCatWrists;

  /// No description provided for @mobilityCatWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get mobilityCatWarmup;

  /// No description provided for @mobilityCatCooldown.
  ///
  /// In en, this message translates to:
  /// **'Cool-down'**
  String get mobilityCatCooldown;

  /// No description provided for @impactLow.
  ///
  /// In en, this message translates to:
  /// **'Low impact'**
  String get impactLow;

  /// No description provided for @impactMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium impact'**
  String get impactMedium;

  /// No description provided for @impactHigh.
  ///
  /// In en, this message translates to:
  /// **'High impact'**
  String get impactHigh;

  /// No description provided for @envGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get envGym;

  /// No description provided for @envPark.
  ///
  /// In en, this message translates to:
  /// **'Park'**
  String get envPark;

  /// No description provided for @envHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get envHome;

  /// No description provided for @envPool.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get envPool;

  /// No description provided for @catalogFilterEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get catalogFilterEnvironment;

  /// No description provided for @setTypeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get setTypeNormal;

  /// No description provided for @setTypeWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get setTypeWarmup;

  /// No description provided for @setTypeDropset.
  ///
  /// In en, this message translates to:
  /// **'Drop set'**
  String get setTypeDropset;

  /// No description provided for @setTypeFailure.
  ///
  /// In en, this message translates to:
  /// **'Failure'**
  String get setTypeFailure;

  /// No description provided for @setTypeMyorep.
  ///
  /// In en, this message translates to:
  /// **'Myo-rep'**
  String get setTypeMyorep;

  /// No description provided for @setTypePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Set type'**
  String get setTypePickerTitle;

  /// No description provided for @setTypeWarmupNote.
  ///
  /// In en, this message translates to:
  /// **'Excluded from effective volume, 1RM & PRs'**
  String get setTypeWarmupNote;

  /// No description provided for @supersetLinkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Link superset group'**
  String get supersetLinkTooltip;

  /// No description provided for @supersetBadge.
  ///
  /// In en, this message translates to:
  /// **'Superset {group}'**
  String supersetBadge(String group);

  /// No description provided for @supersetNone.
  ///
  /// In en, this message translates to:
  /// **'No superset'**
  String get supersetNone;

  /// No description provided for @activeWorkoutTapToFillTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tap to fill previous weight & reps'**
  String get activeWorkoutTapToFillTooltip;

  /// No description provided for @activeWorkoutPlateCalcTooltip.
  ///
  /// In en, this message translates to:
  /// **'Plate calculator'**
  String get activeWorkoutPlateCalcTooltip;

  /// No description provided for @plateCalcEyebrow.
  ///
  /// In en, this message translates to:
  /// **'BARBELL LOADER'**
  String get plateCalcEyebrow;

  /// No description provided for @plateCalcTitle.
  ///
  /// In en, this message translates to:
  /// **'Plate Calculator'**
  String get plateCalcTitle;

  /// No description provided for @plateCalcTargetWeight.
  ///
  /// In en, this message translates to:
  /// **'Target total weight (kg)'**
  String get plateCalcTargetWeight;

  /// No description provided for @plateCalcBarWeight.
  ///
  /// In en, this message translates to:
  /// **'Bar weight'**
  String get plateCalcBarWeight;

  /// No description provided for @plateCalcCustomBar.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get plateCalcCustomBar;

  /// No description provided for @plateCalcCustomBarLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom bar (kg)'**
  String get plateCalcCustomBarLabel;

  /// No description provided for @plateCalcPerSideTitle.
  ///
  /// In en, this message translates to:
  /// **'Plates per side'**
  String get plateCalcPerSideTitle;

  /// No description provided for @plateCalcBarOnly.
  ///
  /// In en, this message translates to:
  /// **'Bar only — no plates needed.'**
  String get plateCalcBarOnly;

  /// No description provided for @plateCalcBelowBar.
  ///
  /// In en, this message translates to:
  /// **'Target weight is below the selected bar weight.'**
  String get plateCalcBelowBar;

  /// No description provided for @plateCalcAchievable.
  ///
  /// In en, this message translates to:
  /// **'Loaded total: {weight} kg'**
  String plateCalcAchievable(String weight);

  /// No description provided for @plateCalcRemainderNote.
  ///
  /// In en, this message translates to:
  /// **'Closest load using 1.25 kg plates ({diff} kg difference).'**
  String plateCalcRemainderNote(String diff);

  /// No description provided for @plateCalcApplyBtn.
  ///
  /// In en, this message translates to:
  /// **'Apply {weight} kg to set'**
  String plateCalcApplyBtn(String weight);

  /// No description provided for @settingsBodyProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Body profile & joint protection'**
  String get settingsBodyProfileSection;

  /// No description provided for @settingsBodyWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Body weight (kg)'**
  String get settingsBodyWeightLabel;

  /// No description provided for @settingsHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (cm, optional)'**
  String get settingsHeightLabel;

  /// No description provided for @settingsSaveProfileBtn.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get settingsSaveProfileBtn;

  /// No description provided for @settingsProfileSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Body profile saved locally.'**
  String get settingsProfileSavedMsg;

  /// No description provided for @settingsBmiLabel.
  ///
  /// In en, this message translates to:
  /// **'BMI {bmi}'**
  String settingsBmiLabel(String bmi);

  /// No description provided for @settingsJointSafeTitle.
  ///
  /// In en, this message translates to:
  /// **'Joint-safe / Low-impact mode'**
  String get settingsJointSafeTitle;

  /// No description provided for @settingsJointSafeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prioritizes low-impact movements and warns about heavy knee load.'**
  String get settingsJointSafeSubtitle;

  /// No description provided for @settingsJointSafeAutoNote.
  ///
  /// In en, this message translates to:
  /// **'Auto-enabled for BMI ≥ 30: favors controlled machines, bike, elliptical, and pool options.'**
  String get settingsJointSafeAutoNote;

  /// No description provided for @generatorEnvironmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Training environment'**
  String get generatorEnvironmentTitle;

  /// No description provided for @generatorEnvironmentDesc.
  ///
  /// In en, this message translates to:
  /// **'Filter exercises by Gym, Park, Home, or Pool (aquatic low-impact).'**
  String get generatorEnvironmentDesc;

  /// No description provided for @generatorJointSafeTitle.
  ///
  /// In en, this message translates to:
  /// **'Joint-safe / Low-impact mode'**
  String get generatorJointSafeTitle;

  /// No description provided for @generatorJointSafeDesc.
  ///
  /// In en, this message translates to:
  /// **'Avoids high knee-impact lifts and favors controlled or aquatic options.'**
  String get generatorJointSafeDesc;

  /// No description provided for @swapJointSafeBanner.
  ///
  /// In en, this message translates to:
  /// **'Joint-safe mode active: avoiding high knee load. Showing low-impact, machine, or pool alternatives first.'**
  String get swapJointSafeBanner;

  /// No description provided for @progressionIncreaseWeightChip.
  ///
  /// In en, this message translates to:
  /// **'Today: {weight} kg × {reps}'**
  String progressionIncreaseWeightChip(String weight, int reps);

  /// No description provided for @progressionIncreaseRepsChip.
  ///
  /// In en, this message translates to:
  /// **'Keep {weight} kg · aim +1 rep'**
  String progressionIncreaseRepsChip(String weight);

  /// No description provided for @progressionMiniDeloadChip.
  ///
  /// In en, this message translates to:
  /// **'Mini-deload: {weight} kg × {reps} (-1 set)'**
  String progressionMiniDeloadChip(String weight, int reps);

  /// No description provided for @progressionMesocycleDeloadChip.
  ///
  /// In en, this message translates to:
  /// **'Deload week: {weight} kg × {reps} ({setsDelta} sets)'**
  String progressionMesocycleDeloadChip(String weight, int reps, int setsDelta);

  /// No description provided for @progressionAppliedMsg.
  ///
  /// In en, this message translates to:
  /// **'Applied target: {weight} kg × {reps}'**
  String progressionAppliedMsg(String weight, int reps);

  /// No description provided for @progressionApplyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tap to apply today\'s target to incomplete sets'**
  String get progressionApplyTooltip;

  /// No description provided for @setRirSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Effort (RIR / RPE)'**
  String get setRirSectionTitle;

  /// No description provided for @setRirNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get setRirNone;

  /// No description provided for @setRirLabel.
  ///
  /// In en, this message translates to:
  /// **'RIR {rir}'**
  String setRirLabel(int rir);

  /// No description provided for @setRirOption.
  ///
  /// In en, this message translates to:
  /// **'RIR {rir} · RPE {rpe}'**
  String setRirOption(int rir, int rpe);

  /// No description provided for @mesocycleSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Active mesocycle'**
  String get mesocycleSectionTitle;

  /// No description provided for @mesocycleEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No active mesocycle'**
  String get mesocycleEmptyTitle;

  /// No description provided for @mesocycleEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Plan a 4–6 week block with an automatic deload week to manage fatigue.'**
  String get mesocycleEmptyDesc;

  /// No description provided for @mesocycleCreateBtn.
  ///
  /// In en, this message translates to:
  /// **'Create mesocycle'**
  String get mesocycleCreateBtn;

  /// No description provided for @mesocycleWeekProgress.
  ///
  /// In en, this message translates to:
  /// **'Week {current} of {total}'**
  String mesocycleWeekProgress(int current, int total);

  /// No description provided for @mesocyclePhaseAccumulation.
  ///
  /// In en, this message translates to:
  /// **'Accumulation phase'**
  String get mesocyclePhaseAccumulation;

  /// No description provided for @mesocyclePhaseDeload.
  ///
  /// In en, this message translates to:
  /// **'Deload week'**
  String get mesocyclePhaseDeload;

  /// No description provided for @mesocyclePhasePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get mesocyclePhasePaused;

  /// No description provided for @mesocycleDeloadBanner.
  ///
  /// In en, this message translates to:
  /// **'Deload week ({current}/{total}): load (~12.5%) and working sets automatically reduced to dissipate fatigue.'**
  String mesocycleDeloadBanner(int current, int total);

  /// No description provided for @mesocycleAdvanceWeekBtn.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get mesocycleAdvanceWeekBtn;

  /// No description provided for @mesocyclePauseBtn.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get mesocyclePauseBtn;

  /// No description provided for @mesocycleResumeBtn.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get mesocycleResumeBtn;

  /// No description provided for @mesocycleRestartBtn.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get mesocycleRestartBtn;

  /// No description provided for @mesocycleDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Configure mesocycle'**
  String get mesocycleDialogTitle;

  /// No description provided for @mesocycleNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Mesocycle name'**
  String get mesocycleNameLabel;

  /// No description provided for @mesocycleDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Hypertrophy Block'**
  String get mesocycleDefaultName;

  /// No description provided for @mesocycleWeeksLabel.
  ///
  /// In en, this message translates to:
  /// **'Block length (weeks)'**
  String get mesocycleWeeksLabel;

  /// No description provided for @mesocycleIncludeDeloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Include deload in final week'**
  String get mesocycleIncludeDeloadLabel;

  /// No description provided for @mesocycleNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get mesocycleNotesLabel;

  /// No description provided for @bodyMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Muscle Recovery Map'**
  String get bodyMapTitle;

  /// No description provided for @bodyMapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any muscle to inspect recovery, 7-day sets and matching exercises.'**
  String get bodyMapSubtitle;

  /// No description provided for @bodyMapFrontView.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get bodyMapFrontView;

  /// No description provided for @bodyMapBackView.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get bodyMapBackView;

  /// No description provided for @bodyMapStatusFresh.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get bodyMapStatusFresh;

  /// No description provided for @bodyMapStatusRecovering.
  ///
  /// In en, this message translates to:
  /// **'Recovering'**
  String get bodyMapStatusRecovering;

  /// No description provided for @bodyMapStatusFatigued.
  ///
  /// In en, this message translates to:
  /// **'Fatigued'**
  String get bodyMapStatusFatigued;

  /// No description provided for @bodyMapRecoveryPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% recovered'**
  String bodyMapRecoveryPercent(int percent);

  /// No description provided for @bodyMapLastTrained.
  ///
  /// In en, this message translates to:
  /// **'Last trained: {when}'**
  String bodyMapLastTrained(String when);

  /// No description provided for @bodyMapNeverTrained.
  ///
  /// In en, this message translates to:
  /// **'Not trained in recent sessions'**
  String get bodyMapNeverTrained;

  /// No description provided for @bodyMapHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String bodyMapHoursAgo(int hours);

  /// No description provided for @bodyMapDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days}d ago'**
  String bodyMapDaysAgo(int days);

  /// No description provided for @bodyMapWeeklySets.
  ///
  /// In en, this message translates to:
  /// **'{sets} effective sets (last 7d)'**
  String bodyMapWeeklySets(int sets);

  /// No description provided for @bodyMapSoreTag.
  ///
  /// In en, this message translates to:
  /// **'Reported sore in morning check-in'**
  String get bodyMapSoreTag;

  /// No description provided for @bodyMapViewExercisesBtn.
  ///
  /// In en, this message translates to:
  /// **'Explore {muscle} exercises'**
  String bodyMapViewExercisesBtn(String muscle);

  /// No description provided for @bodyMapLowImpactApplied.
  ///
  /// In en, this message translates to:
  /// **'Low-impact filter applied automatically'**
  String get bodyMapLowImpactApplied;

  /// No description provided for @bodyZoneChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get bodyZoneChest;

  /// No description provided for @bodyZoneBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get bodyZoneBack;

  /// No description provided for @bodyZoneShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get bodyZoneShoulders;

  /// No description provided for @bodyZoneBiceps.
  ///
  /// In en, this message translates to:
  /// **'Biceps'**
  String get bodyZoneBiceps;

  /// No description provided for @bodyZoneTriceps.
  ///
  /// In en, this message translates to:
  /// **'Triceps'**
  String get bodyZoneTriceps;

  /// No description provided for @bodyZoneForearms.
  ///
  /// In en, this message translates to:
  /// **'Forearms'**
  String get bodyZoneForearms;

  /// No description provided for @bodyZoneCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get bodyZoneCore;

  /// No description provided for @bodyZoneQuads.
  ///
  /// In en, this message translates to:
  /// **'Quads'**
  String get bodyZoneQuads;

  /// No description provided for @bodyZoneHamstrings.
  ///
  /// In en, this message translates to:
  /// **'Hamstrings'**
  String get bodyZoneHamstrings;

  /// No description provided for @bodyZoneGlutes.
  ///
  /// In en, this message translates to:
  /// **'Glutes'**
  String get bodyZoneGlutes;

  /// No description provided for @bodyZoneCalves.
  ///
  /// In en, this message translates to:
  /// **'Calves'**
  String get bodyZoneCalves;

  /// No description provided for @todayBodyMapSummary.
  ///
  /// In en, this message translates to:
  /// **'Recovery map: {fresh} fresh · {recovering} recovering · {fatigued} fatigued'**
  String todayBodyMapSummary(int fresh, int recovering, int fatigued);

  /// No description provided for @visualGuidePhaseStart.
  ///
  /// In en, this message translates to:
  /// **'Phase 1 · Start'**
  String get visualGuidePhaseStart;

  /// No description provided for @visualGuidePhaseExecution.
  ///
  /// In en, this message translates to:
  /// **'Phase 2 · Execution'**
  String get visualGuidePhaseExecution;

  /// No description provided for @visualGuidePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get visualGuidePause;

  /// No description provided for @visualGuideResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get visualGuideResume;

  /// No description provided for @visualGuideSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed {speed}'**
  String visualGuideSpeed(String speed);

  /// No description provided for @visualGuideOfflineLabel.
  ///
  /// In en, this message translates to:
  /// **'Offline vector guide'**
  String get visualGuideOfflineLabel;

  /// No description provided for @workoutScanPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan routine / machines (Photo)'**
  String get workoutScanPhotoTitle;

  /// No description provided for @workoutScanPhotoSub.
  ///
  /// In en, this message translates to:
  /// **'Offline OCR for park signs & gym boards'**
  String get workoutScanPhotoSub;

  /// No description provided for @scannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Routine Scanner'**
  String get scannerTitle;

  /// No description provided for @scannerStep1Badge.
  ///
  /// In en, this message translates to:
  /// **'STEP 1 · CAPTURE OR PASTE'**
  String get scannerStep1Badge;

  /// No description provided for @scannerStep2Badge.
  ///
  /// In en, this message translates to:
  /// **'STEP 2 · REVIEW DETECTED ITEMS'**
  String get scannerStep2Badge;

  /// No description provided for @scannerIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn any park sign or printed routine into a workout'**
  String get scannerIntroTitle;

  /// No description provided for @scannerIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'Snap a photo of outdoor park stations, gym machines, or a written routine. Offline OCR maps items directly to your FormLab catalog.'**
  String get scannerIntroDesc;

  /// No description provided for @scannerCameraBtn.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get scannerCameraBtn;

  /// No description provided for @scannerGalleryBtn.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get scannerGalleryBtn;

  /// No description provided for @scannerPasteBtn.
  ///
  /// In en, this message translates to:
  /// **'Paste or type text manually'**
  String get scannerPasteBtn;

  /// No description provided for @scannerPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Example: ELLIPTICAL, WALK, LEGS, ARMS, ROWER, PULL-UP BARS'**
  String get scannerPasteHint;

  /// No description provided for @scannerAnalyzeTextBtn.
  ///
  /// In en, this message translates to:
  /// **'Analyze text'**
  String get scannerAnalyzeTextBtn;

  /// No description provided for @scannerProcessing.
  ///
  /// In en, this message translates to:
  /// **'Reading text offline...'**
  String get scannerProcessing;

  /// No description provided for @scannerPermissionError.
  ///
  /// In en, this message translates to:
  /// **'Camera or gallery access was denied. You can retry or paste the sign text manually below.'**
  String get scannerPermissionError;

  /// No description provided for @scannerNoTextError.
  ///
  /// In en, this message translates to:
  /// **'No readable text was detected in the photo. Try a clearer shot or paste the text manually.'**
  String get scannerNoTextError;

  /// No description provided for @scannerNoMatchesError.
  ///
  /// In en, this message translates to:
  /// **'Text was read, but no matching machines or exercises were recognized. Try editing or pasting clearer names.'**
  String get scannerNoMatchesError;

  /// No description provided for @scannerDetectedEnv.
  ///
  /// In en, this message translates to:
  /// **'Detected: {env}'**
  String scannerDetectedEnv(String env);

  /// No description provided for @scannerCardioSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Cardio equipment detected'**
  String get scannerCardioSectionTitle;

  /// No description provided for @scannerCardioSectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Separated into your Cardio module:'**
  String get scannerCardioSectionDesc;

  /// No description provided for @scannerLogCardioBtn.
  ///
  /// In en, this message translates to:
  /// **'Log cardio'**
  String get scannerLogCardioBtn;

  /// No description provided for @scannerExercisesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Detected exercises ({count})'**
  String scannerExercisesSectionTitle(int count);

  /// No description provided for @scannerDetectedTag.
  ///
  /// In en, this message translates to:
  /// **'Detected: \"{raw}\"'**
  String scannerDetectedTag(String raw);

  /// No description provided for @scannerJointSafeAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Adjusted for low impact'**
  String get scannerJointSafeAdjusted;

  /// No description provided for @scannerSwapExerciseBtn.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get scannerSwapExerciseBtn;

  /// No description provided for @scannerDefaultWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Start weight'**
  String get scannerDefaultWeightLabel;

  /// No description provided for @scannerCreateRoutineBtn.
  ///
  /// In en, this message translates to:
  /// **'Create routine'**
  String get scannerCreateRoutineBtn;

  /// No description provided for @scannerRoutineCreatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Scanned routine saved and ready to train!'**
  String get scannerRoutineCreatedMsg;

  /// No description provided for @scannerRetryBtn.
  ///
  /// In en, this message translates to:
  /// **'Scan another photo'**
  String get scannerRetryBtn;

  /// No description provided for @scannerDefaultRoutineName.
  ///
  /// In en, this message translates to:
  /// **'{env} · Scanned Routine'**
  String scannerDefaultRoutineName(String env);

  /// No description provided for @drawerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adaptive Training · Offline-First'**
  String get drawerSubtitle;

  /// No description provided for @drawerSettingsHeader.
  ///
  /// In en, this message translates to:
  /// **'Settings submenu'**
  String get drawerSettingsHeader;

  /// No description provided for @settingsCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get settingsCategoryAll;

  /// No description provided for @settingsCategoryAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsCategoryAppearance;

  /// No description provided for @settingsCategoryProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile & Joint Safety'**
  String get settingsCategoryProfile;

  /// No description provided for @settingsCategoryTraining.
  ///
  /// In en, this message translates to:
  /// **'Training & Mesocycles'**
  String get settingsCategoryTraining;

  /// No description provided for @settingsCategoryIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Integrations & Wearables'**
  String get settingsCategoryIntegrations;

  /// No description provided for @settingsLoadIncrementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Default load increments'**
  String get settingsLoadIncrementsTitle;

  /// No description provided for @settingsLoadIncrementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Barbell & compounds: +2.5 kg · Dumbbells & isolation: +1.25 kg (used by double progression).'**
  String get settingsLoadIncrementsSubtitle;

  /// No description provided for @settingsHealthConnectSyncBtn.
  ///
  /// In en, this message translates to:
  /// **'Sync Health Connect now'**
  String get settingsHealthConnectSyncBtn;

  /// No description provided for @settingsHealthConnectSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing biometrics...'**
  String get settingsHealthConnectSyncing;

  /// No description provided for @healthConnectSyncedBadge.
  ///
  /// In en, this message translates to:
  /// **'Synced with Health Connect'**
  String get healthConnectSyncedBadge;

  /// No description provided for @healthConnectBiometricsSummary.
  ///
  /// In en, this message translates to:
  /// **'Sleep {sleep} · RHR {rhr} · HRV {hrv}'**
  String healthConnectBiometricsSummary(String sleep, String rhr, String hrv);

  /// No description provided for @healthConnectUnavailableMsg.
  ///
  /// In en, this message translates to:
  /// **'Health Connect is not installed or unavailable on this device. Manual check-in remains active.'**
  String get healthConnectUnavailableMsg;

  /// No description provided for @healthConnectDeniedMsg.
  ///
  /// In en, this message translates to:
  /// **'Health Connect permissions were not granted. You can still use manual check-in.'**
  String get healthConnectDeniedMsg;

  /// No description provided for @healthConnectNoDataMsg.
  ///
  /// In en, this message translates to:
  /// **'Connected to Health Connect, but no sleep/RHR/HRV records were found in the last 24h.'**
  String get healthConnectNoDataMsg;

  /// No description provided for @healthConnectSyncedMsg.
  ///
  /// In en, this message translates to:
  /// **'Biometrics synced from Health Connect and ready for today\'s check-in.'**
  String get healthConnectSyncedMsg;

  /// No description provided for @checkinHealthConnectEditNote.
  ///
  /// In en, this message translates to:
  /// **'Pre-filled from Health Connect. You can adjust any value manually.'**
  String get checkinHealthConnectEditNote;

  /// No description provided for @settingsWearOsTitle.
  ///
  /// In en, this message translates to:
  /// **'Wear OS Companion'**
  String get settingsWearOsTitle;

  /// No description provided for @settingsWearOsDesc.
  ///
  /// In en, this message translates to:
  /// **'Standalone watch module (wear_os/) using WearSyncPayload JSON over Wear Data Layer API.'**
  String get settingsWearOsDesc;

  /// No description provided for @settingsWearOsCheckBtn.
  ///
  /// In en, this message translates to:
  /// **'Check watch connection'**
  String get settingsWearOsCheckBtn;

  /// No description provided for @settingsWearOsConnectedMsg.
  ///
  /// In en, this message translates to:
  /// **'Wear OS watch connected and ready to receive active workouts.'**
  String get settingsWearOsConnectedMsg;

  /// No description provided for @settingsWearOsDisconnectedMsg.
  ///
  /// In en, this message translates to:
  /// **'No Wear OS watch paired right now. Data Layer bridge (com.zonocapensis.formlab/wear_sync) is ready.'**
  String get settingsWearOsDisconnectedMsg;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsGeminiTestBtn.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get settingsGeminiTestBtn;

  /// No description provided for @settingsGeminiTestingBtn.
  ///
  /// In en, this message translates to:
  /// **'Testing...'**
  String get settingsGeminiTestingBtn;

  /// No description provided for @settingsGeminiTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connected to Gemini successfully · Model: {model}'**
  String settingsGeminiTestSuccess(String model);

  /// No description provided for @settingsGeminiTestMissingKey.
  ///
  /// In en, this message translates to:
  /// **'Enter a Gemini API Key first to test the connection.'**
  String get settingsGeminiTestMissingKey;

  /// No description provided for @settingsGeminiTestErrorHttp.
  ///
  /// In en, this message translates to:
  /// **'HTTP {code}: {reason}'**
  String settingsGeminiTestErrorHttp(int code, String reason);

  /// No description provided for @settingsGeminiTestErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection failed: {reason}'**
  String settingsGeminiTestErrorNetwork(String reason);

  /// No description provided for @settingsGeminiModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Gemini model'**
  String get settingsGeminiModelLabel;

  /// No description provided for @settingsGeminiModelHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Test to discover available models for your API key.'**
  String get settingsGeminiModelHint;

  /// No description provided for @settingsGeminiModelSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Gemini model updated: {model}'**
  String settingsGeminiModelSavedMsg(String model);

  /// No description provided for @trainingGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Training goal'**
  String get trainingGoalLabel;

  /// No description provided for @trainingGoalFatLoss.
  ///
  /// In en, this message translates to:
  /// **'Fat loss'**
  String get trainingGoalFatLoss;

  /// No description provided for @trainingGoalRecomposition.
  ///
  /// In en, this message translates to:
  /// **'Recomposition'**
  String get trainingGoalRecomposition;

  /// No description provided for @trainingGoalMuscleGain.
  ///
  /// In en, this message translates to:
  /// **'Muscle gain'**
  String get trainingGoalMuscleGain;

  /// No description provided for @trainingGoalMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get trainingGoalMaintenance;

  /// No description provided for @muscleLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Muscle base / experience'**
  String get muscleLevelLabel;

  /// No description provided for @muscleLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get muscleLevelBeginner;

  /// No description provided for @muscleLevelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get muscleLevelIntermediate;

  /// No description provided for @muscleLevelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get muscleLevelAdvanced;

  /// No description provided for @bodyFatLabel.
  ///
  /// In en, this message translates to:
  /// **'Body fat % (optional)'**
  String get bodyFatLabel;

  /// No description provided for @bodyCompSelfLabel.
  ///
  /// In en, this message translates to:
  /// **'Body composition (if % unknown)'**
  String get bodyCompSelfLabel;

  /// No description provided for @bodyCompLeanAthletic.
  ///
  /// In en, this message translates to:
  /// **'Lean / Athletic'**
  String get bodyCompLeanAthletic;

  /// No description provided for @bodyCompAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get bodyCompAverage;

  /// No description provided for @bodyCompHighFat.
  ///
  /// In en, this message translates to:
  /// **'High body fat / Overweight'**
  String get bodyCompHighFat;

  /// No description provided for @macrolabImportProfileBtn.
  ///
  /// In en, this message translates to:
  /// **'Import profile from MacroLab'**
  String get macrolabImportProfileBtn;

  /// No description provided for @macrolabImportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Import MacroLab profile'**
  String get macrolabImportDialogTitle;

  /// No description provided for @macrolabImportDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'Paste the MacroLab JSON or a formlab://profile?... link to sync weight, height, body fat, goal and muscle base.'**
  String get macrolabImportDialogDesc;

  /// No description provided for @macrolabImportApplyBtn.
  ///
  /// In en, this message translates to:
  /// **'Import & apply'**
  String get macrolabImportApplyBtn;

  /// No description provided for @macrolabImportInvalidMsg.
  ///
  /// In en, this message translates to:
  /// **'Could not parse MacroLab JSON or formlab://profile link. Check the format and try again.'**
  String get macrolabImportInvalidMsg;

  /// No description provided for @macrolabImportSuccessMsg.
  ///
  /// In en, this message translates to:
  /// **'Profile synced from MacroLab and exercise recommendations updated.'**
  String get macrolabImportSuccessMsg;

  /// No description provided for @macrolabImportNewerLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local profile is newer'**
  String get macrolabImportNewerLocalTitle;

  /// No description provided for @macrolabImportNewerLocalDesc.
  ///
  /// In en, this message translates to:
  /// **'Your local FormLab profile was updated more recently than this MacroLab payload. Do you want to overwrite it anyway?'**
  String get macrolabImportNewerLocalDesc;

  /// No description provided for @macrolabImportOverwriteBtn.
  ///
  /// In en, this message translates to:
  /// **'Overwrite anyway'**
  String get macrolabImportOverwriteBtn;

  /// No description provided for @macrolabImportKeepLocalBtn.
  ///
  /// In en, this message translates to:
  /// **'Keep local'**
  String get macrolabImportKeepLocalBtn;

  /// No description provided for @macrolabLastSyncLabel.
  ///
  /// In en, this message translates to:
  /// **'Last MacroLab sync: {timestamp}'**
  String macrolabLastSyncLabel(String timestamp);

  /// No description provided for @macrolabDeepLinkIncomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync profile from MacroLab?'**
  String get macrolabDeepLinkIncomingTitle;

  /// No description provided for @profileStrategyLowImpact.
  ///
  /// In en, this message translates to:
  /// **'Low-impact joint protection'**
  String get profileStrategyLowImpact;

  /// No description provided for @profileStrategyRecomp.
  ///
  /// In en, this message translates to:
  /// **'Controlled compounds · 60–90s rest'**
  String get profileStrategyRecomp;

  /// No description provided for @profileStrategyHypertrophy.
  ///
  /// In en, this message translates to:
  /// **'Heavy compounds & progressive overload'**
  String get profileStrategyHypertrophy;

  /// No description provided for @profileStrategyStandard.
  ///
  /// In en, this message translates to:
  /// **'Balanced standard plan'**
  String get profileStrategyStandard;

  /// No description provided for @profileAdaptedFromMacroLabBanner.
  ///
  /// In en, this message translates to:
  /// **'Adapted to your MacroLab profile: {goal} · {strategy}'**
  String profileAdaptedFromMacroLabBanner(String goal, String strategy);

  /// No description provided for @profileAdaptedBanner.
  ///
  /// In en, this message translates to:
  /// **'Adapted to your profile: {goal} · {strategy}'**
  String profileAdaptedBanner(String goal, String strategy);

  /// No description provided for @profileHighBmiMuscularNote.
  ///
  /// In en, this message translates to:
  /// **'High BMI with lean/muscular composition detected: heavy compounds stay enabled (no forced low-impact penalty).'**
  String get profileHighBmiMuscularNote;

  /// No description provided for @profileLowImpactCardioHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested low-impact cardio: elliptical, walking, bike or pool.'**
  String get profileLowImpactCardioHint;

  /// No description provided for @catalogProfileLowImpactHint.
  ///
  /// In en, this message translates to:
  /// **'Profile recommends low-impact exercises'**
  String get catalogProfileLowImpactHint;

  /// No description provided for @workoutDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'You have an unfinished session'**
  String get workoutDraftTitle;

  /// No description provided for @workoutDraftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{dayName} · {completedSets} sets logged · {exercises} exercises'**
  String workoutDraftSubtitle(String dayName, int completedSets, int exercises);

  /// No description provided for @workoutDraftResumeBtn.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get workoutDraftResumeBtn;

  /// No description provided for @workoutDraftDiscardBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get workoutDraftDiscardBtn;

  /// No description provided for @workoutDraftLaterBtn.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get workoutDraftLaterBtn;

  /// No description provided for @workoutDraftDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard your unfinished session \"{dayName}\"? Saved draft progress will be removed.'**
  String workoutDraftDiscardConfirm(String dayName);

  /// No description provided for @customExerciseCreateBtn.
  ///
  /// In en, this message translates to:
  /// **'Create exercise'**
  String get customExerciseCreateBtn;

  /// No description provided for @customExerciseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit custom exercise'**
  String get customExerciseEditTitle;

  /// No description provided for @customExerciseCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New custom exercise'**
  String get customExerciseCreateTitle;

  /// No description provided for @customExerciseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get customExerciseNameLabel;

  /// No description provided for @customExerciseNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the exercise'**
  String get customExerciseNameRequired;

  /// No description provided for @customExercisePrimaryMuscle.
  ///
  /// In en, this message translates to:
  /// **'Primary muscle'**
  String get customExercisePrimaryMuscle;

  /// No description provided for @customExerciseSecondaryMuscles.
  ///
  /// In en, this message translates to:
  /// **'Secondary muscles (optional)'**
  String get customExerciseSecondaryMuscles;

  /// No description provided for @customExerciseEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get customExerciseEquipment;

  /// No description provided for @customExerciseEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get customExerciseEnvironment;

  /// No description provided for @customExerciseImpact.
  ///
  /// In en, this message translates to:
  /// **'Joint impact level'**
  String get customExerciseImpact;

  /// No description provided for @customExerciseBadge.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customExerciseBadge;

  /// No description provided for @customExerciseSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Custom exercise saved.'**
  String get customExerciseSavedMsg;

  /// No description provided for @customExerciseDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Custom exercise deleted.'**
  String get customExerciseDeletedMsg;

  /// No description provided for @customExerciseDeleteInUseMsg.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete because it is used in saved routines or workouts.'**
  String get customExerciseDeleteInUseMsg;

  /// No description provided for @customExerciseDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete custom exercise \"{name}\"?'**
  String customExerciseDeleteConfirm(String name);

  /// No description provided for @settingsWeightUnitTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight unit'**
  String get settingsWeightUnitTitle;

  /// No description provided for @settingsWeightUnitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display weights in kg or lb (stored internally in kg for data integrity).'**
  String get settingsWeightUnitSubtitle;

  /// No description provided for @settingsWakelockTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake during workouts'**
  String get settingsWakelockTitle;

  /// No description provided for @settingsWakelockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prevents screen lock while an active workout session is open.'**
  String get settingsWakelockSubtitle;

  /// No description provided for @settingsRestNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest timer background alerts'**
  String get settingsRestNotifTitle;

  /// No description provided for @settingsRestNotifSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule a local notification when rest completes (Android 13+ permission).'**
  String get settingsRestNotifSubtitle;

  /// No description provided for @restNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest finished!'**
  String get restNotifTitle;

  /// No description provided for @restNotifBody.
  ///
  /// In en, this message translates to:
  /// **'Time for your next set of {exercise}.'**
  String restNotifBody(String exercise);

  /// No description provided for @settingsBackupSection.
  ///
  /// In en, this message translates to:
  /// **'Data & Backups'**
  String get settingsBackupSection;

  /// No description provided for @settingsBackupDesc.
  ///
  /// In en, this message translates to:
  /// **'Export or restore your local routines, workouts, check-ins, mesocycles and custom exercises. Gemini API keys are never exported.'**
  String get settingsBackupDesc;

  /// No description provided for @settingsBackupExportJsonBtn.
  ///
  /// In en, this message translates to:
  /// **'Export full backup (JSON)'**
  String get settingsBackupExportJsonBtn;

  /// No description provided for @settingsBackupRestoreJsonBtn.
  ///
  /// In en, this message translates to:
  /// **'Restore backup (JSON)'**
  String get settingsBackupRestoreJsonBtn;

  /// No description provided for @settingsBackupExportCsvBtn.
  ///
  /// In en, this message translates to:
  /// **'Export workouts (CSV)'**
  String get settingsBackupExportCsvBtn;

  /// No description provided for @settingsBackupExportedMsg.
  ///
  /// In en, this message translates to:
  /// **'Backup ready to save or share.'**
  String get settingsBackupExportedMsg;

  /// No description provided for @settingsBackupCsvExportedMsg.
  ///
  /// In en, this message translates to:
  /// **'Workouts CSV ready to open in Excel or Sheets.'**
  String get settingsBackupCsvExportedMsg;

  /// No description provided for @settingsBackupRestoreDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore FormLab backup'**
  String get settingsBackupRestoreDialogTitle;

  /// No description provided for @settingsBackupRestorePickFileBtn.
  ///
  /// In en, this message translates to:
  /// **'Choose .json file'**
  String get settingsBackupRestorePickFileBtn;

  /// No description provided for @settingsBackupRestoreOrPaste.
  ///
  /// In en, this message translates to:
  /// **'Or paste backup JSON below:'**
  String get settingsBackupRestoreOrPaste;

  /// No description provided for @settingsBackupRestoreInvalidMsg.
  ///
  /// In en, this message translates to:
  /// **'Invalid FormLab backup JSON file.'**
  String get settingsBackupRestoreInvalidMsg;

  /// No description provided for @settingsBackupRestorePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm restore'**
  String get settingsBackupRestorePreviewTitle;

  /// No description provided for @settingsBackupRestorePreviewSummary.
  ///
  /// In en, this message translates to:
  /// **'Found {routines} routines, {sessions} sessions ({sets} sets), {checkins} check-ins, {mesocycles} mesocycles and {customExercises} custom exercises. Existing records are preserved.'**
  String settingsBackupRestorePreviewSummary(
    int routines,
    int sessions,
    int sets,
    int checkins,
    int mesocycles,
    int customExercises,
  );

  /// No description provided for @settingsBackupRestoreConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Restore & merge'**
  String get settingsBackupRestoreConfirmBtn;

  /// No description provided for @settingsBackupRestoreSuccessMsg.
  ///
  /// In en, this message translates to:
  /// **'Backup restored: +{routines} routines, +{sessions} sessions, +{customExercises} custom exercises.'**
  String settingsBackupRestoreSuccessMsg(
    int routines,
    int sessions,
    int customExercises,
  );

  /// No description provided for @medicalDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Health & safety notice'**
  String get medicalDisclaimerTitle;

  /// No description provided for @medicalDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'Training, low-impact, and AI Coach recommendations are for informational purposes only and do not substitute professional medical or physiotherapy advice.'**
  String get medicalDisclaimerBody;

  /// No description provided for @equipKettlebell.
  ///
  /// In en, this message translates to:
  /// **'Kettlebell'**
  String get equipKettlebell;

  /// No description provided for @patternLowImpactCardio.
  ///
  /// In en, this message translates to:
  /// **'Low-impact cardio'**
  String get patternLowImpactCardio;

  /// No description provided for @difficultyBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get difficultyBeginner;

  /// No description provided for @difficultyIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get difficultyIntermediate;

  /// No description provided for @difficultyAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get difficultyAdvanced;

  /// No description provided for @detailMusclesTitle.
  ///
  /// In en, this message translates to:
  /// **'Target muscles'**
  String get detailMusclesTitle;

  /// No description provided for @detailPrimaryMuscleLabel.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get detailPrimaryMuscleLabel;

  /// No description provided for @detailSecondaryMusclesLabel.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get detailSecondaryMusclesLabel;

  /// No description provided for @settingsBackupPhotosLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Body measurements are included in JSON backups; private progress photos remain strictly stored on this device.'**
  String get settingsBackupPhotosLocalNote;

  /// No description provided for @bodyTrackingSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Body measurements & progress'**
  String get bodyTrackingSectionTitle;

  /// No description provided for @bodyTrackingSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Objective, private tracking stored exclusively on your device.'**
  String get bodyTrackingSectionSubtitle;

  /// No description provided for @bodyTrackingTabMeasurements.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get bodyTrackingTabMeasurements;

  /// No description provided for @bodyTrackingTabPhotos.
  ///
  /// In en, this message translates to:
  /// **'Private photos'**
  String get bodyTrackingTabPhotos;

  /// No description provided for @bodyMeasurementAddBtn.
  ///
  /// In en, this message translates to:
  /// **'Log measurements'**
  String get bodyMeasurementAddBtn;

  /// No description provided for @bodyMeasurementFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Log body measurements'**
  String get bodyMeasurementFormTitle;

  /// No description provided for @bodyMeasurementFormOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'All fields are optional. Fill in only what you want to record.'**
  String get bodyMeasurementFormOptionalHint;

  /// No description provided for @bodyMeasurementAtLeastOneError.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one measurement or note before saving.'**
  String get bodyMeasurementAtLeastOneError;

  /// No description provided for @bodyMeasurementSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Body measurements saved.'**
  String get bodyMeasurementSavedMsg;

  /// No description provided for @bodyMeasurementTrendMetricLabel.
  ///
  /// In en, this message translates to:
  /// **'Metric to chart'**
  String get bodyMeasurementTrendMetricLabel;

  /// No description provided for @bodyMeasurementChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log at least two dates for this metric to view its trend line.'**
  String get bodyMeasurementChartEmpty;

  /// No description provided for @bodyMeasurementChartSingle.
  ///
  /// In en, this message translates to:
  /// **'Current entry: {value}. Add another date to view the trend line.'**
  String bodyMeasurementChartSingle(String value);

  /// No description provided for @bodyMeasurementHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Chronological history'**
  String get bodyMeasurementHistoryTitle;

  /// No description provided for @bodyMeasurementHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No body measurements logged yet.'**
  String get bodyMeasurementHistoryEmpty;

  /// No description provided for @bodyMeasurementNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get bodyMeasurementNotesLabel;

  /// No description provided for @bodyMeasurementDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get bodyMeasurementDeleteTitle;

  /// No description provided for @bodyMeasurementDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the body measurement entry from {date}?'**
  String bodyMeasurementDeleteConfirm(String date);

  /// No description provided for @bodyMetricWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get bodyMetricWeight;

  /// No description provided for @bodyMetricBodyFat.
  ///
  /// In en, this message translates to:
  /// **'Body fat'**
  String get bodyMetricBodyFat;

  /// No description provided for @bodyMetricWaist.
  ///
  /// In en, this message translates to:
  /// **'Waist'**
  String get bodyMetricWaist;

  /// No description provided for @bodyMetricChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get bodyMetricChest;

  /// No description provided for @bodyMetricArmLeft.
  ///
  /// In en, this message translates to:
  /// **'Left arm'**
  String get bodyMetricArmLeft;

  /// No description provided for @bodyMetricArmRight.
  ///
  /// In en, this message translates to:
  /// **'Right arm'**
  String get bodyMetricArmRight;

  /// No description provided for @bodyMetricThighLeft.
  ///
  /// In en, this message translates to:
  /// **'Left thigh'**
  String get bodyMetricThighLeft;

  /// No description provided for @bodyMetricThighRight.
  ///
  /// In en, this message translates to:
  /// **'Right thigh'**
  String get bodyMetricThighRight;

  /// No description provided for @bodyMetricHip.
  ///
  /// In en, this message translates to:
  /// **'Hip'**
  String get bodyMetricHip;

  /// No description provided for @bodyMetricNeck.
  ///
  /// In en, this message translates to:
  /// **'Neck'**
  String get bodyMetricNeck;

  /// No description provided for @bodyPhotoPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your photos are stored exclusively inside FormLab\'s private internal directory (never in the public gallery or sent to servers/AI).'**
  String get bodyPhotoPrivacyNote;

  /// No description provided for @bodyPhotoAngleFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get bodyPhotoAngleFront;

  /// No description provided for @bodyPhotoAngleSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get bodyPhotoAngleSide;

  /// No description provided for @bodyPhotoAngleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get bodyPhotoAngleBack;

  /// No description provided for @bodyPhotoTakeBtn.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get bodyPhotoTakeBtn;

  /// No description provided for @bodyPhotoGalleryBtn.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get bodyPhotoGalleryBtn;

  /// No description provided for @bodyPhotoEmptyAngle.
  ///
  /// In en, this message translates to:
  /// **'No photos saved yet for the {angle} angle.'**
  String bodyPhotoEmptyAngle(String angle);

  /// No description provided for @bodyPhotoCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Side-by-side comparison'**
  String get bodyPhotoCompareTitle;

  /// No description provided for @bodyPhotoDateALabel.
  ///
  /// In en, this message translates to:
  /// **'Date A'**
  String get bodyPhotoDateALabel;

  /// No description provided for @bodyPhotoDateBLabel.
  ///
  /// In en, this message translates to:
  /// **'Date B'**
  String get bodyPhotoDateBLabel;

  /// No description provided for @bodyPhotoNeedTwoHint.
  ///
  /// In en, this message translates to:
  /// **'Add one more photo at this angle to enable side-by-side comparison.'**
  String get bodyPhotoNeedTwoHint;

  /// No description provided for @bodyPhotoSavedListTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved photos ({count})'**
  String bodyPhotoSavedListTitle(int count);

  /// No description provided for @bodyPhotoSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Photo saved to private storage.'**
  String get bodyPhotoSavedMsg;

  /// No description provided for @bodyPhotoDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Photo removed from device.'**
  String get bodyPhotoDeletedMsg;

  /// No description provided for @bodyPhotoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete private photo'**
  String get bodyPhotoDeleteTitle;

  /// No description provided for @bodyPhotoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This deletes both the database entry and the physical file on this device. Continue?'**
  String get bodyPhotoDeleteConfirm;

  /// No description provided for @bodyPhotoPermissionError.
  ///
  /// In en, this message translates to:
  /// **'Could not access camera or gallery.'**
  String get bodyPhotoPermissionError;

  /// No description provided for @settingsBackupImportExternalCsvBtn.
  ///
  /// In en, this message translates to:
  /// **'Import from Hevy / Strong (CSV)'**
  String get settingsBackupImportExternalCsvBtn;

  /// No description provided for @csvImportInvalidMsg.
  ///
  /// In en, this message translates to:
  /// **'Could not recognize a valid Hevy or Strong CSV file.'**
  String get csvImportInvalidMsg;

  /// No description provided for @csvImportPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Import preview'**
  String get csvImportPreviewTitle;

  /// No description provided for @csvImportSourceBadge.
  ///
  /// In en, this message translates to:
  /// **'Detected source: {source}'**
  String csvImportSourceBadge(String source);

  /// No description provided for @csvImportStatSessions.
  ///
  /// In en, this message translates to:
  /// **'{count} sessions'**
  String csvImportStatSessions(int count);

  /// No description provided for @csvImportStatSets.
  ///
  /// In en, this message translates to:
  /// **'{count} sets'**
  String csvImportStatSets(int count);

  /// No description provided for @csvImportStatMatched.
  ///
  /// In en, this message translates to:
  /// **'{count} matched'**
  String csvImportStatMatched(int count);

  /// No description provided for @csvImportStatNew.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String csvImportStatNew(int count);

  /// No description provided for @csvImportDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range: {range}'**
  String csvImportDateRange(String range);

  /// No description provided for @csvImportWeightUnitTitle.
  ///
  /// In en, this message translates to:
  /// **'CSV weight unit'**
  String get csvImportWeightUnitTitle;

  /// No description provided for @csvImportWeightUnitAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Automatically detected from the CSV header ({unit}). You can override it if needed.'**
  String csvImportWeightUnitAutoHint(String unit);

  /// No description provided for @csvImportWeightUnitManualHint.
  ///
  /// In en, this message translates to:
  /// **'The CSV header does not specify a weight unit. Choose how weights should be imported.'**
  String get csvImportWeightUnitManualHint;

  /// No description provided for @csvImportExercisesHeader.
  ///
  /// In en, this message translates to:
  /// **'Exercise mapping ({count})'**
  String csvImportExercisesHeader(int count);

  /// No description provided for @csvImportBadgeMatched.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get csvImportBadgeMatched;

  /// No description provided for @csvImportBadgeNewCustom.
  ///
  /// In en, this message translates to:
  /// **'New custom'**
  String get csvImportBadgeNewCustom;

  /// No description provided for @csvImportLinkedTarget.
  ///
  /// In en, this message translates to:
  /// **'Linked to: {name}'**
  String csvImportLinkedTarget(String name);

  /// No description provided for @csvImportWillCreateCustom.
  ///
  /// In en, this message translates to:
  /// **'Will be created automatically as a custom exercise.'**
  String get csvImportWillCreateCustom;

  /// No description provided for @csvImportLinkBtn.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get csvImportLinkBtn;

  /// No description provided for @csvImportMakeCustomBtn.
  ///
  /// In en, this message translates to:
  /// **'Create custom'**
  String get csvImportMakeCustomBtn;

  /// No description provided for @csvImportConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Import {count} sessions'**
  String csvImportConfirmBtn(int count);

  /// No description provided for @csvImportSuccessMsg.
  ///
  /// In en, this message translates to:
  /// **'History imported: {sessions} sessions ({sets} sets).'**
  String csvImportSuccessMsg(int sessions, int sets);

  /// No description provided for @csvImportSuccessWithSkippedMsg.
  ///
  /// In en, this message translates to:
  /// **'Imported {sessions} sessions ({sets} sets). Skipped {skipped} duplicates.'**
  String csvImportSuccessWithSkippedMsg(int sessions, int sets, int skipped);

  /// No description provided for @presetProgramsTitle.
  ///
  /// In en, this message translates to:
  /// **'Preset programs'**
  String get presetProgramsTitle;

  /// No description provided for @presetProgramsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Structured blocks with double progression, RIR targets, and automatic deload.'**
  String get presetProgramsSubtitle;

  /// No description provided for @presetProgramsBtn.
  ///
  /// In en, this message translates to:
  /// **'Preset programs'**
  String get presetProgramsBtn;

  /// No description provided for @presetProgramsBtnSub.
  ///
  /// In en, this message translates to:
  /// **'Full Body, Upper/Lower, PPL & Low-impact'**
  String get presetProgramsBtnSub;

  /// No description provided for @presetProgramActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Week {current} of {total} · {name}'**
  String presetProgramActiveBadge(int current, int total, String name);

  /// No description provided for @presetProgramDeloadShort.
  ///
  /// In en, this message translates to:
  /// **'Deload'**
  String get presetProgramDeloadShort;

  /// No description provided for @presetProgramActiveTag.
  ///
  /// In en, this message translates to:
  /// **'Active program'**
  String get presetProgramActiveTag;

  /// No description provided for @presetProgramWeeksBadge.
  ///
  /// In en, this message translates to:
  /// **'{weeks} weeks'**
  String presetProgramWeeksBadge(int weeks);

  /// No description provided for @presetProgramDaysBadge.
  ///
  /// In en, this message translates to:
  /// **'{days} days/wk'**
  String presetProgramDaysBadge(int days);

  /// No description provided for @presetProgramDeloadBadge.
  ///
  /// In en, this message translates to:
  /// **'Deload week'**
  String get presetProgramDeloadBadge;

  /// No description provided for @presetProgramLowImpactBadge.
  ///
  /// In en, this message translates to:
  /// **'Low impact'**
  String get presetProgramLowImpactBadge;

  /// No description provided for @presetProgramPreviewBtn.
  ///
  /// In en, this message translates to:
  /// **'Preview & activate'**
  String get presetProgramPreviewBtn;

  /// No description provided for @presetProgramProgressionTitle.
  ///
  /// In en, this message translates to:
  /// **'Progression structure'**
  String get presetProgramProgressionTitle;

  /// No description provided for @presetProgramJointSafeBanner.
  ///
  /// In en, this message translates to:
  /// **'Your profile recommends joint protection. When previewing any program, we will offer to automatically adapt higher-impact exercises.'**
  String get presetProgramJointSafeBanner;

  /// No description provided for @presetProgramJointSafeToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap higher-impact exercises'**
  String get presetProgramJointSafeToggleTitle;

  /// No description provided for @presetProgramJointSafeToggleSubProfile.
  ///
  /// In en, this message translates to:
  /// **'Recommended by your body profile or low-impact mode ({count} adjustments).'**
  String presetProgramJointSafeToggleSubProfile(int count);

  /// No description provided for @presetProgramJointSafeToggleSubDefault.
  ///
  /// In en, this message translates to:
  /// **'Uses low-impact biomechanical equivalents ({count} adaptable exercises).'**
  String presetProgramJointSafeToggleSubDefault(int count);

  /// No description provided for @presetProgramSwapsAppliedTitle.
  ///
  /// In en, this message translates to:
  /// **'Low-impact substitutions ({count})'**
  String presetProgramSwapsAppliedTitle(int count);

  /// No description provided for @presetProgramDaysHeader.
  ///
  /// In en, this message translates to:
  /// **'Weekly split ({days} days)'**
  String presetProgramDaysHeader(int days);

  /// No description provided for @presetProgramSetsRepsMeta.
  ///
  /// In en, this message translates to:
  /// **'{sets} sets × {reps} reps · RIR {rir} · {rest}s'**
  String presetProgramSetsRepsMeta(int sets, String reps, int rir, int rest);

  /// No description provided for @presetProgramSwappedChip.
  ///
  /// In en, this message translates to:
  /// **'Adapted'**
  String get presetProgramSwappedChip;

  /// No description provided for @presetProgramActivateBtn.
  ///
  /// In en, this message translates to:
  /// **'Activate program'**
  String get presetProgramActivateBtn;

  /// No description provided for @presetProgramActivatingBtn.
  ///
  /// In en, this message translates to:
  /// **'Activating...'**
  String get presetProgramActivatingBtn;

  /// No description provided for @presetProgramActivatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Program \"{name}\" activated: routine and mesocycle configured.'**
  String presetProgramActivatedMsg(String name);

  /// No description provided for @presetProgramActivatedWithSwapsMsg.
  ///
  /// In en, this message translates to:
  /// **'Program \"{name}\" activated with {swaps} low-impact substitutions.'**
  String presetProgramActivatedWithSwapsMsg(String name, int swaps);

  /// No description provided for @weeklyAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly AI Analysis'**
  String get weeklyAiTitle;

  /// No description provided for @weeklyAiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Interprets your 7-day volume, recovery, PRs, and plateaus.'**
  String get weeklyAiSubtitle;

  /// No description provided for @weeklyAiNoKeyDesc.
  ///
  /// In en, this message translates to:
  /// **'Configure your personal Gemini API Key in Settings to receive a structured weekly review from your local metrics (no photos or personal data sent).'**
  String get weeklyAiNoKeyDesc;

  /// No description provided for @weeklyAiOpenSettingsBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → AI Coach'**
  String get weeklyAiOpenSettingsBtn;

  /// No description provided for @weeklyAiGenerateBtn.
  ///
  /// In en, this message translates to:
  /// **'Generate weekly analysis'**
  String get weeklyAiGenerateBtn;

  /// No description provided for @weeklyAiRefreshBtn.
  ///
  /// In en, this message translates to:
  /// **'Refresh analysis'**
  String get weeklyAiRefreshBtn;

  /// No description provided for @weeklyAiGeneratingBtn.
  ///
  /// In en, this message translates to:
  /// **'Analyzing week...'**
  String get weeklyAiGeneratingBtn;

  /// No description provided for @weeklyAiPreviewDataBtn.
  ///
  /// In en, this message translates to:
  /// **'View sent data'**
  String get weeklyAiPreviewDataBtn;

  /// No description provided for @weeklyAiPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Data sent to Gemini'**
  String get weeklyAiPreviewTitle;

  /// No description provided for @weeklyAiPreviewPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only this anonymized training and recovery metrics summary is sent. Private photos, names, emails, personal notes, and API keys are never included.'**
  String get weeklyAiPreviewPrivacyNote;

  /// No description provided for @weeklyAiCachedMeta.
  ///
  /// In en, this message translates to:
  /// **'Cached locally · {model} · {date}'**
  String weeklyAiCachedMeta(String model, String date);

  /// No description provided for @weeklyAiEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the button to analyze your last 7 days. Results are cached locally so reopening this tab uses zero tokens.'**
  String get weeklyAiEmptyHint;

  /// No description provided for @weeklyAiNoWorkoutsHint.
  ///
  /// In en, this message translates to:
  /// **'No strength sessions logged in the last 7 days; the analysis will focus on recovery and a smooth restart.'**
  String get weeklyAiNoWorkoutsHint;

  /// No description provided for @weeklyAiBlock1Title.
  ///
  /// In en, this message translates to:
  /// **'1. Week summary'**
  String get weeklyAiBlock1Title;

  /// No description provided for @weeklyAiBlock2Title.
  ///
  /// In en, this message translates to:
  /// **'2. Watch items & plateaus'**
  String get weeklyAiBlock2Title;

  /// No description provided for @weeklyAiBlock3Title.
  ///
  /// In en, this message translates to:
  /// **'3. Suggested adjustments'**
  String get weeklyAiBlock3Title;

  /// No description provided for @weeklyAiBlock4Title.
  ///
  /// In en, this message translates to:
  /// **'4. Focus for next week'**
  String get weeklyAiBlock4Title;

  /// No description provided for @weeklyAiErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Could not generate analysis: {reason}'**
  String weeklyAiErrorPrefix(String reason);

  /// No description provided for @weeklyAiAdvisoryNote.
  ///
  /// In en, this message translates to:
  /// **'This analysis interprets your local metrics for informational guidance only; it does not edit your routines or substitute professional medical advice.'**
  String get weeklyAiAdvisoryNote;

  /// No description provided for @homeWidgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Workout'**
  String get homeWidgetTitle;

  /// No description provided for @homeWidgetRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get homeWidgetRestDay;

  /// No description provided for @homeWidgetReadyStatus.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get homeWidgetReadyStatus;

  /// No description provided for @homeWidgetDoneTodayStatus.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get homeWidgetDoneTodayStatus;

  /// No description provided for @homeWidgetGoalMetStatus.
  ///
  /// In en, this message translates to:
  /// **'Goal met'**
  String get homeWidgetGoalMetStatus;

  /// No description provided for @homeWidgetTrainCta.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get homeWidgetTrainCta;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
