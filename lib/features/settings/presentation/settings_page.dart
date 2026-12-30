import 'package:material_ui/material_ui.dart';

import '../../../core/ai/ai_settings_repository.dart';
import '../../../core/ai/gemini_coach_service.dart';
import '../../../core/backup/data_backup_service.dart';
import '../../../core/backup/external_workout_importer.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/ecosystem/cheflab_launcher_helper.dart';
import '../../../core/ecosystem/ecosystem_sync_service.dart';
import '../../../core/ecosystem/health_connect_readiness_service.dart';
import '../../../core/ecosystem/macrolab_profile_sync_service.dart';
import '../../../core/ecosystem/wear_os_sync_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/training_preferences_repository.dart';
import '../../../core/profile/body_composition_ui_helper.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../../core/widgets/section_card.dart';
import '../../mobility/data/mobility_repository.dart';
import '../../workout/data/exercise_repository.dart';
import '../../workout/data/mesocycle_repository.dart';
import '../../workout/domain/mesocycle.dart';
import '../../workout/domain/rest_timer_notification_service.dart';
import '../../workout/presentation/widgets/mesocycle_card.dart';
import 'widgets/external_import_preview_sheet.dart';

/// Secciones estructuradas del submenú de Ajustes.
enum SettingsSection { all, appearance, profile, training, integrations }

/// Pantalla de Ajustes organizada en submenú estructurado:
/// Apariencia e idioma, Perfil y seguridad articular, Entrenamiento y mesociclos,
/// e Integraciones y Wearables.
class SettingsPage extends StatefulWidget {
  SettingsPage({
    super.key,
    required this.themeController,
    LocaleController? localeController,
    this.initialSection = SettingsSection.all,
    this.embedded = false,
    this.aiSettingsRepository,
    this.coachService,
    this.mobilityRepository,
    this.ecosystemService,
    this.healthConnectService,
    this.wearOsSyncService,
    this.profileSyncService,
    this.userProfileRepository,
    this.mesocycleRepository,
    this.trainingPreferencesRepository,
    this.backupService,
    this.externalWorkoutImporter,
    this.exerciseRepository,
    this.restNotificationService,
    this.onProfileUpdated,
  }) : localeController = localeController ?? LocaleController();

  final ThemeController themeController;
  final LocaleController localeController;
  final SettingsSection initialSection;
  final bool embedded;
  final AiSettingsRepository? aiSettingsRepository;
  final GeminiCoachService? coachService;
  final MobilityRepository? mobilityRepository;
  final EcosystemSyncService? ecosystemService;
  final HealthConnectReadinessService? healthConnectService;
  final WearOsSyncService? wearOsSyncService;
  final MacroLabProfileSyncService? profileSyncService;
  final UserProfileRepository? userProfileRepository;
  final MesocycleRepository? mesocycleRepository;
  final TrainingPreferencesRepository? trainingPreferencesRepository;
  final DataBackupService? backupService;
  final ExternalWorkoutImporter? externalWorkoutImporter;
  final ExerciseRepository? exerciseRepository;
  final RestTimerNotificationService? restNotificationService;
  final VoidCallback? onProfileUpdated;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final AiSettingsRepository _aiSettingsRepository;
  late final GeminiCoachService _coachService;
  late final MobilityRepository _mobilityRepository;
  late final EcosystemSyncService _ecosystemService;
  late final HealthConnectReadinessService _healthConnectService;
  late final WearOsSyncService _wearOsSyncService;
  late final MacroLabProfileSyncService _profileSyncService;
  late final UserProfileRepository _userProfileRepository;
  late final MesocycleRepository _mesocycleRepository;
  late final TrainingPreferencesRepository _trainingPreferencesRepository;
  late final DataBackupService _backupService;
  late final ExternalWorkoutImporter _externalImporter;
  late final ExerciseRepository _exerciseRepository;
  late final RestTimerNotificationService _restNotificationService;
  final TextEditingController _apiKeyController = TextEditingController();

  late SettingsSection _selectedSection;
  bool _obscureKey = true;
  bool _hasSavedKey = false;
  bool _loadingKey = true;
  bool _testingApiKey = false;
  bool _backupBusy = false;
  GeminiConnectionTestResult? _geminiTestResult;
  String? _selectedGeminiModel;
  List<GeminiModelInfo> _availableGeminiModels = const <GeminiModelInfo>[];
  bool _healthConnectEnabled = false;
  bool _syncingHealthConnect = false;
  HealthConnectBiometrics? _lastSyncedBiometrics;
  UserBodyProfile _bodyProfile = const UserBodyProfile();
  Mesocycle? _mesocycle;
  TrainingPreferences _trainingPrefs = const TrainingPreferences();
  MobilityReminderConfig _mobilityReminder = const MobilityReminderConfig(
    enabled: false,
    hour: 16,
    minute: 0,
  );

  @override
  void initState() {
    super.initState();
    _selectedSection = widget.initialSection;
    _aiSettingsRepository =
        widget.aiSettingsRepository ?? AiSettingsRepository();
    _coachService =
        widget.coachService ??
        GeminiCoachService(settingsRepository: _aiSettingsRepository);
    _mobilityRepository = widget.mobilityRepository ?? MobilityRepository();
    _ecosystemService = widget.ecosystemService ?? EcosystemSyncService();
    _healthConnectService =
        widget.healthConnectService ?? HealthConnectReadinessService();
    _wearOsSyncService = widget.wearOsSyncService ?? WearOsSyncService();
    _profileSyncService =
        widget.profileSyncService ?? MacroLabProfileSyncService();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _mesocycleRepository = widget.mesocycleRepository ?? MesocycleRepository();
    _trainingPreferencesRepository =
        widget.trainingPreferencesRepository ?? TrainingPreferencesRepository();
    _backupService = widget.backupService ?? DataBackupService();
    _externalImporter =
        widget.externalWorkoutImporter ?? ExternalWorkoutImporter();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _restNotificationService =
        widget.restNotificationService ?? RestTimerNotificationService();
    _loadSettings();
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSection != widget.initialSection &&
        _selectedSection != widget.initialSection) {
      setState(() {
        _selectedSection = widget.initialSection;
      });
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  bool _showSection(SettingsSection section) =>
      _selectedSection == SettingsSection.all || _selectedSection == section;

  Future<void> _loadSettings() async {
    final stored = await _aiSettingsRepository.getGeminiApiKey();
    final savedModel = await _aiSettingsRepository.getSelectedGeminiModel();
    final reminder = await _mobilityRepository.getReminderConfig();
    final healthConnect = await _ecosystemService.isHealthConnectEnabled();
    final profile = await _userProfileRepository.getProfile();
    final mesocycle = await _mesocycleRepository.getLatestMesocycle();
    final trainingPrefs = await _trainingPreferencesRepository
        .loadPreferences();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasSavedKey = stored != null && stored.isNotEmpty;
      if (_hasSavedKey) {
        _apiKeyController.text = stored!;
      }
      _selectedGeminiModel = savedModel;
      _mobilityReminder = reminder;
      _healthConnectEnabled = healthConnect;
      _bodyProfile = profile;
      _mesocycle = mesocycle;
      _trainingPrefs = trainingPrefs;
      _loadingKey = false;
    });
  }

  Future<void> _setWeightUnit(WeightUnit unit) async {
    setState(() {
      _trainingPrefs = _trainingPrefs.copyWith(weightUnit: unit);
    });
    await _trainingPreferencesRepository.setWeightUnit(unit);
  }

  Future<void> _toggleKeepScreenAwake(bool enabled) async {
    setState(() {
      _trainingPrefs = _trainingPrefs.copyWith(keepScreenAwake: enabled);
    });
    await _trainingPreferencesRepository.setKeepScreenAwake(enabled);
  }

  Future<void> _toggleRestTimerNotifications(bool enabled) async {
    setState(() {
      _trainingPrefs = _trainingPrefs.copyWith(
        restTimerNotificationsEnabled: enabled,
      );
    });
    await _trainingPreferencesRepository.setRestTimerNotificationsEnabled(
      enabled,
    );
    if (enabled) {
      await _restNotificationService.requestPermissionIfNeeded();
    } else {
      await _restNotificationService.cancelRestNotification();
    }
  }

  Future<void> _exportFullBackupJson() async {
    if (_backupBusy) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _backupBusy = true);
    try {
      await _backupService.shareBackupJsonFile();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.settingsBackupExportedMsg),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e, st) {
      logAppError('SettingsPage._exportFullBackupJson', e, st);
    } finally {
      if (mounted) {
        setState(() => _backupBusy = false);
      }
    }
  }

  Future<void> _exportWorkoutsCsv() async {
    if (_backupBusy) {
      return;
    }
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    setState(() => _backupBusy = true);
    try {
      await _backupService.shareWorkoutsCsvFile(
        unit: _trainingPrefs.weightUnit,
        languageCode: lang,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.settingsBackupCsvExportedMsg),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e, st) {
      logAppError('SettingsPage._exportWorkoutsCsv', e, st);
    } finally {
      if (mounted) {
        setState(() => _backupBusy = false);
      }
    }
  }

  Future<void> _restoreBackupJson() async {
    if (_backupBusy) {
      return;
    }
    final l10n = context.l10n;
    final bundle = await showDialog<FormLabBackupBundle>(
      context: context,
      builder: (_) => _RestoreBackupInputDialog(backupService: _backupService),
    );
    if (bundle == null || !mounted) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsBackupRestorePreviewTitle),
        content: Text(
          l10n.settingsBackupRestorePreviewSummary(
            bundle.routines.length,
            bundle.workoutSessions.length,
            bundle.totalSetsCount,
            bundle.dailyCheckins.length,
            bundle.mesocycles.length,
            bundle.customExercises.length,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsBackupRestoreConfirmBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _backupBusy = true);
    try {
      final result = await _backupService.restoreBackup(bundle);
      await _loadSettings();
      widget.onProfileUpdated?.call();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.settingsBackupRestoreSuccessMsg(
                result.routinesRestored,
                result.sessionsRestored,
                result.customExercisesRestored,
              ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e, st) {
      logAppError('SettingsPage._restoreBackupJson', e, st);
    } finally {
      if (mounted) {
        setState(() => _backupBusy = false);
      }
    }
  }

  Future<void> _importExternalCsv() async {
    if (_backupBusy) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _backupBusy = true);
    ExternalImportPreview? preview;
    try {
      final rawCsv = await _externalImporter.pickCsvFileContent();
      if (rawCsv == null || rawCsv.trim().isEmpty || !mounted) {
        return;
      }
      final catalog = await _exerciseRepository.getExercises();
      preview = await _externalImporter.parseCsvInBackground(
        rawCsv,
        catalog: catalog,
        defaultWeightUnit: _trainingPrefs.weightUnit,
      );
      if (!mounted) {
        return;
      }
      if (preview == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.csvImportInvalidMsg),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    } catch (e, st) {
      logAppError('SettingsPage._importExternalCsv.parse', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.csvImportInvalidMsg),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      return;
    } finally {
      if (mounted) {
        setState(() => _backupBusy = false);
      }
    }

    if (!mounted) {
      return;
    }
    final confirmation = await ExternalImportPreviewSheet.show(
      context,
      preview: preview,
      exerciseRepository: _exerciseRepository,
    );
    if (confirmation == null || !mounted) {
      return;
    }

    setState(() => _backupBusy = true);
    try {
      final result = await _externalImporter.commitImport(
        preview: preview,
        mappingsBySourceName: confirmation.mappingsBySourceName,
        weightUnit: confirmation.weightUnit,
      );
      await _loadSettings();
      widget.onProfileUpdated?.call();
      if (!mounted) {
        return;
      }
      final message = result.sessionsSkippedDuplicates > 0
          ? l10n.csvImportSuccessWithSkippedMsg(
              result.sessionsImported,
              result.setsImported,
              result.sessionsSkippedDuplicates,
            )
          : l10n.csvImportSuccessMsg(
              result.sessionsImported,
              result.setsImported,
            );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
    } catch (e, st) {
      logAppError('SettingsPage._importExternalCsv.commit', e, st);
    } finally {
      if (mounted) {
        setState(() => _backupBusy = false);
      }
    }
  }

  Future<void> _editMesocycle() async {
    final result = await MesocycleConfigDialog.show(
      context,
      initial: _mesocycle,
    );
    if (result == null) {
      return;
    }
    await _mesocycleRepository.saveMesocycle(result);
    final updated = await _mesocycleRepository.getLatestMesocycle();
    if (mounted) {
      setState(() => _mesocycle = updated);
    }
  }

  Future<void> _advanceMesocycleWeek() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    final updated = await _mesocycleRepository.advanceWeek(current);
    if (mounted) {
      setState(() => _mesocycle = updated);
    }
  }

  Future<void> _toggleMesocyclePause() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    final updated = await _mesocycleRepository.togglePaused(current);
    if (mounted) {
      setState(() => _mesocycle = updated);
    }
  }

  Future<void> _restartMesocycle() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    final updated = await _mesocycleRepository.restart(current);
    if (mounted) {
      setState(() => _mesocycle = updated);
    }
  }

  Future<void> _toggleJointSafeMode(bool enabled) async {
    final updated = _bodyProfile.copyWith(
      preferJointSafeExercises: enabled,
      profileUpdatedAt: DateTime.now(),
    );
    setState(() => _bodyProfile = updated);
    await _userProfileRepository.saveProfile(updated);
    widget.onProfileUpdated?.call();
  }

  Future<void> _importProfileFromMacroLab() async {
    final l10n = context.l10n;
    final merged = await BodyCompositionUiHelper.showMacroLabImportDialog(
      context,
      currentProfile: _bodyProfile,
      syncService: _profileSyncService,
    );
    if (merged == null || !mounted) {
      return;
    }
    setState(() => _bodyProfile = merged);
    await _userProfileRepository.saveProfile(merged);
    widget.onProfileUpdated?.call();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.macrolabImportSuccessMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _editBodyProfileDialog() async {
    final l10n = context.l10n;
    final weightController = TextEditingController(
      text: _bodyProfile.bodyWeightKg != null
          ? _bodyProfile.bodyWeightKg!.toStringAsFixed(1)
          : '',
    );
    final heightController = TextEditingController(
      text: _bodyProfile.heightCm != null
          ? _bodyProfile.heightCm!.toStringAsFixed(0)
          : '',
    );
    final bodyFatController = TextEditingController(
      text: _bodyProfile.bodyFatPercent != null
          ? _bodyProfile.bodyFatPercent!.toStringAsFixed(1)
          : '',
    );
    var selectedGoal = _bodyProfile.trainingGoal;
    var selectedMuscle = _bodyProfile.muscleLevel;
    var selectedSelfComp = _bodyProfile.selfAssessedBodyComp;

    final saved = await showDialog<UserBodyProfile>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (innerContext, setDialogState) {
            final theme = Theme.of(innerContext);
            return AlertDialog(
              title: Text(l10n.settingsBodyProfileSection),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      controller: weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.settingsBodyWeightLabel,
                        hintText: '75.0',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: heightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.settingsHeightLabel,
                        hintText: '175',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bodyFatController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.bodyFatLabel,
                        hintText: '18.5',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.bodyCompSelfLabel,
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: SelfAssessedBodyComp.values
                          .map(
                            (comp) => ChoiceChip(
                              label: Text(
                                BodyCompositionUiHelper.selfCompLabel(
                                  comp,
                                  l10n,
                                ),
                              ),
                              selected: selectedSelfComp == comp,
                              onSelected: (selected) {
                                setDialogState(() {
                                  selectedSelfComp = selected ? comp : null;
                                });
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.trainingGoalLabel,
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: TrainingGoal.values
                          .map(
                            (goal) => ChoiceChip(
                              label: Text(
                                BodyCompositionUiHelper.goalLabel(goal, l10n),
                              ),
                              selected: selectedGoal == goal,
                              onSelected: (selected) {
                                setDialogState(() {
                                  selectedGoal = selected ? goal : null;
                                });
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.muscleLevelLabel,
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: MuscleLevel.values
                          .map(
                            (level) => ChoiceChip(
                              label: Text(
                                BodyCompositionUiHelper.muscleLevelLabel(
                                  level,
                                  l10n,
                                ),
                              ),
                              selected: selectedMuscle == level,
                              onSelected: (selected) {
                                setDialogState(() {
                                  selectedMuscle = selected ? level : null;
                                });
                              },
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () {
                    final parsedWeight = double.tryParse(
                      weightController.text.trim().replaceAll(',', '.'),
                    );
                    final parsedHeight = double.tryParse(
                      heightController.text.trim().replaceAll(',', '.'),
                    );
                    final parsedBodyFat = double.tryParse(
                      bodyFatController.text.trim().replaceAll(',', '.'),
                    );
                    final validBodyFat =
                        parsedBodyFat != null &&
                        parsedBodyFat >= 3 &&
                        parsedBodyFat <= 65;
                    final next = _bodyProfile.copyWith(
                      bodyWeightKg: parsedWeight,
                      clearBodyWeight:
                          parsedWeight == null || parsedWeight <= 0,
                      heightCm: parsedHeight,
                      clearHeight: parsedHeight == null || parsedHeight <= 0,
                      bodyFatPercent: validBodyFat ? parsedBodyFat : null,
                      clearBodyFatPercent: !validBodyFat,
                      trainingGoal: selectedGoal,
                      clearTrainingGoal: selectedGoal == null,
                      muscleLevel: selectedMuscle,
                      clearMuscleLevel: selectedMuscle == null,
                      selfAssessedBodyComp: selectedSelfComp,
                      clearSelfAssessedBodyComp: selectedSelfComp == null,
                      profileUpdatedAt: DateTime.now(),
                    );
                    Navigator.of(dialogContext).pop(next);
                  },
                  child: Text(l10n.settingsSaveProfileBtn),
                ),
              ],
            );
          },
        );
      },
    );

    weightController.dispose();
    heightController.dispose();
    bodyFatController.dispose();

    if (saved == null || !mounted) {
      return;
    }
    setState(() => _bodyProfile = saved);
    await _userProfileRepository.saveProfile(saved);
    widget.onProfileUpdated?.call();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.settingsProfileSavedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _toggleHealthConnect(bool enabled) async {
    setState(() => _healthConnectEnabled = enabled);
    await _ecosystemService.setHealthConnectEnabled(enabled);
  }

  Future<void> _syncHealthConnectNow() async {
    if (_syncingHealthConnect) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _syncingHealthConnect = true);
    final result = await _healthConnectService.fetchLatestBiometrics(
      requestPermissions: true,
    );
    if (!mounted) {
      return;
    }
    if (result.isSynced) {
      await _ecosystemService.setHealthConnectEnabled(true);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _syncingHealthConnect = false;
      if (result.isSynced) {
        _healthConnectEnabled = true;
        _lastSyncedBiometrics = result.biometrics;
      }
    });

    final message = switch (result.status) {
      HealthConnectSyncStatus.synced => l10n.healthConnectSyncedMsg,
      HealthConnectSyncStatus.unavailable => l10n.healthConnectUnavailableMsg,
      HealthConnectSyncStatus.permissionDenied => l10n.healthConnectDeniedMsg,
      HealthConnectSyncStatus.noRecentData => l10n.healthConnectNoDataMsg,
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _checkWearOsConnection() async {
    final l10n = context.l10n;
    final connected = await _wearOsSyncService.isWatchConnected();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            connected
                ? l10n.settingsWearOsConnectedMsg
                : l10n.settingsWearOsDisconnectedMsg,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _exportTodayJsonForMacrolab() async {
    final l10n = context.l10n;
    final export = await _ecosystemService.buildDailyExport();
    if (!mounted) {
      return;
    }
    final prettyJson = export.toPrettyJson();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.settingsMacrolabDialogTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.settingsMacrolabDialogDesc,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    prettyJson,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonClose),
            ),
            FilledButton.icon(
              onPressed: () async {
                await _ecosystemService.copyExportToClipboard(export);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(l10n.settingsMacrolabCopiedMsg),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: Text(l10n.settingsMacrolabCopyJson),
            ),
          ],
        );
      },
    );
  }

  Future<void> _launchChefLabPreview() async {
    final export = await _ecosystemService.buildDailyExport();
    if (!mounted) {
      return;
    }
    await launchChefLabWithFeedback(
      context,
      service: _ecosystemService,
      caloriesBurned: export.caloriasEstimadas > 0
          ? export.caloriasEstimadas
          : 350,
      workoutType: export.tipoEntreno,
    );
  }

  Future<void> _toggleMobilityReminder(bool enabled) async {
    final updated = _mobilityReminder.copyWith(enabled: enabled);
    setState(() => _mobilityReminder = updated);
    await _mobilityRepository.saveReminderConfig(updated);
  }

  Future<void> _pickMobilityReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _mobilityReminder.hour,
        minute: _mobilityReminder.minute,
      ),
    );
    if (picked == null || !mounted) {
      return;
    }
    final updated = _mobilityReminder.copyWith(
      enabled: true,
      hour: picked.hour,
      minute: picked.minute,
    );
    setState(() => _mobilityReminder = updated);
    await _mobilityRepository.saveReminderConfig(updated);
  }

  Future<void> _saveApiKey() async {
    final l10n = context.l10n;
    final raw = _apiKeyController.text.trim();
    if (raw.isEmpty) {
      await _clearApiKey();
      return;
    }
    await _aiSettingsRepository.saveGeminiApiKey(raw);
    if (!mounted) {
      return;
    }
    setState(() {
      _hasSavedKey = true;
      _geminiTestResult = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.settingsGeminiKeySavedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _testGeminiApiKey() async {
    if (_testingApiKey) {
      return;
    }
    setState(() {
      _testingApiKey = true;
      _geminiTestResult = null;
    });
    final result = await _coachService.testConnection(
      apiKeyOverride: _apiKeyController.text.trim(),
      preferredModel: _selectedGeminiModel,
    );
    if (!mounted) {
      return;
    }

    var nextSelectedModel = _selectedGeminiModel;
    if (result.success && result.modelUsed.isNotEmpty) {
      nextSelectedModel = result.modelUsed;
      await _aiSettingsRepository.saveSelectedGeminiModel(nextSelectedModel);
    } else if (result.availableModels.isNotEmpty) {
      final hasCurrent =
          nextSelectedModel != null &&
          result.availableModels.any((m) => m.id == nextSelectedModel);
      if (!hasCurrent) {
        final preferred = GeminiCoachService.pickPreferredFlashModel(
          result.availableModels,
        );
        if (preferred != null) {
          nextSelectedModel = preferred.id;
          await _aiSettingsRepository.saveSelectedGeminiModel(
            nextSelectedModel,
          );
        }
      }
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _testingApiKey = false;
      _geminiTestResult = result;
      if (result.availableModels.isNotEmpty) {
        _availableGeminiModels = result.availableModels;
      }
      _selectedGeminiModel = nextSelectedModel;
    });
  }

  Future<void> _onSelectGeminiModel(String? modelId) async {
    if (modelId == null || modelId.trim().isEmpty) {
      return;
    }
    final l10n = context.l10n;
    await _aiSettingsRepository.saveSelectedGeminiModel(modelId);
    if (!mounted) {
      return;
    }
    setState(() {
      _selectedGeminiModel = modelId;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.settingsGeminiModelSavedMsg(modelId)),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  List<GeminiModelInfo> get _modelDropdownItems {
    final items = List<GeminiModelInfo>.from(_availableGeminiModels);
    final selected = _selectedGeminiModel;
    if (selected != null &&
        selected.isNotEmpty &&
        !items.any((m) => m.id == selected)) {
      items.insert(0, GeminiModelInfo(id: selected, displayName: selected));
    }
    return items;
  }

  Future<void> _clearApiKey() async {
    final l10n = context.l10n;
    await _aiSettingsRepository.clearGeminiApiKey();
    await _aiSettingsRepository.saveSelectedGeminiModel(null);
    _apiKeyController.clear();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasSavedKey = false;
      _geminiTestResult = null;
      _selectedGeminiModel = null;
      _availableGeminiModels = const <GeminiModelInfo>[];
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.settingsGeminiKeyClearedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _sectionLabel(SettingsSection section) {
    final l10n = context.l10n;
    return switch (section) {
      SettingsSection.all => l10n.settingsCategoryAll,
      SettingsSection.appearance => l10n.settingsCategoryAppearance,
      SettingsSection.profile => l10n.settingsCategoryProfile,
      SettingsSection.training => l10n.settingsCategoryTraining,
      SettingsSection.integrations => l10n.settingsCategoryIntegrations,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final bodyContent = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: SettingsSection.values
                .map(
                  (section) => ChoiceChip(
                    label: Text(_sectionLabel(section)),
                    selected: _selectedSection == section,
                    onSelected: (_) {
                      setState(() => _selectedSection = section);
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 16),

          // ── 1. Apariencia e idioma ────────────────────────────────────
          if (_showSection(SettingsSection.appearance)) ...<Widget>[
            SectionHeader(title: l10n.settingsCategoryAppearance),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.settingsThemeTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsThemeSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: widget.themeController,
                    builder: (context, _) {
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: const Icon(
                                Icons.brightness_auto_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.settingsThemeSystem),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: const Icon(
                                Icons.light_mode_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.settingsThemeLight),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: const Icon(
                                Icons.dark_mode_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.settingsThemeDark),
                            ),
                          ],
                          selected: <ThemeMode>{
                            widget.themeController.themeMode,
                          },
                          onSelectionChanged: (selection) {
                            widget.themeController.setThemeMode(
                              selection.first,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionHeader(title: l10n.settingsLanguageSection),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.translate_rounded,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.settingsLanguageTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsLanguageSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: widget.localeController,
                    builder: (context, _) {
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppLocaleOption>(
                          segments: <ButtonSegment<AppLocaleOption>>[
                            ButtonSegment<AppLocaleOption>(
                              value: AppLocaleOption.system,
                              label: Text(l10n.settingsLanguageSystem),
                            ),
                            ButtonSegment<AppLocaleOption>(
                              value: AppLocaleOption.spanish,
                              label: Text(l10n.settingsLanguageSpanish),
                            ),
                            ButtonSegment<AppLocaleOption>(
                              value: AppLocaleOption.english,
                              label: Text(l10n.settingsLanguageEnglish),
                            ),
                          ],
                          selected: <AppLocaleOption>{
                            widget.localeController.option,
                          },
                          onSelectionChanged: (selection) {
                            widget.localeController.setLocaleOption(
                              selection.first,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── 2. Perfil y seguridad articular ───────────────────────────
          if (_showSection(SettingsSection.profile)) ...<Widget>[
            SectionHeader(title: l10n.settingsCategoryProfile),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.monitor_weight_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _bodyProfile.bodyWeightKg != null
                                  ? '${_bodyProfile.bodyWeightKg!.toStringAsFixed(1)} kg'
                                        '${_bodyProfile.heightCm != null ? ' · ${_bodyProfile.heightCm!.toStringAsFixed(0)} cm' : ''}'
                                  : l10n.settingsBodyWeightLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                            if (_bodyProfile.bmi != null ||
                                _bodyProfile.bodyFatPercent != null ||
                                _bodyProfile.trainingGoal != null ||
                                _bodyProfile.muscleLevel != null ||
                                _bodyProfile.selfAssessedBodyComp !=
                                    null) ...<Widget>[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: <Widget>[
                                  if (_bodyProfile.bmi != null)
                                    StatusPill(
                                      label: l10n.settingsBmiLabel(
                                        _bodyProfile.bmi!.toStringAsFixed(1),
                                      ),
                                      color: _bodyProfile.shouldProtectJoints
                                          ? colors.readinessYellow
                                          : colors.readinessGreen,
                                    ),
                                  if (_bodyProfile.bodyFatPercent != null)
                                    StatusPill(
                                      label:
                                          '${_bodyProfile.bodyFatPercent!.toStringAsFixed(1)}% BF',
                                      color: colorScheme.primary,
                                    ),
                                  if (_bodyProfile.trainingGoal != null)
                                    StatusPill(
                                      label: BodyCompositionUiHelper.goalLabel(
                                        _bodyProfile.trainingGoal!,
                                        l10n,
                                      ),
                                      color: colorScheme.secondary,
                                    ),
                                  if (_bodyProfile.muscleLevel != null)
                                    StatusPill(
                                      label:
                                          BodyCompositionUiHelper.muscleLevelLabel(
                                            _bodyProfile.muscleLevel!,
                                            l10n,
                                          ),
                                      color: colorScheme.secondary,
                                    ),
                                  if (_bodyProfile.bodyFatPercent == null &&
                                      _bodyProfile.selfAssessedBodyComp != null)
                                    StatusPill(
                                      label:
                                          BodyCompositionUiHelper.selfCompLabel(
                                            _bodyProfile.selfAssessedBodyComp!,
                                            l10n,
                                          ),
                                      color: colorScheme.primary,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _editBodyProfileDialog,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Text(l10n.commonEdit),
                      ),
                    ],
                  ),
                  if (_bodyProfile.hasCompositionData) ...<Widget>[
                    const SizedBox(height: 12),
                    BodyCompositionBanner(profile: _bodyProfile),
                  ],
                  if (_bodyProfile.macrolabSyncedAt != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      l10n.macrolabLastSyncLabel(
                        BodyCompositionUiHelper.formatSyncTimestamp(
                          _bodyProfile.macrolabSyncedAt!,
                        ),
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _importProfileFromMacroLab,
                      icon: const Icon(Icons.sync_alt_rounded, size: 18),
                      label: Text(l10n.macrolabImportProfileBtn),
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.health_and_safety_outlined,
                        color: _bodyProfile.shouldProtectJoints
                            ? colors.readinessGreen
                            : colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsJointSafeTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              _bodyProfile
                                      .compositionAssessment
                                      .isHighBmiMuscularOverride
                                  ? l10n.profileHighBmiMuscularNote
                                  : _bodyProfile.shouldProtectJoints &&
                                        !_bodyProfile.preferJointSafeExercises
                                  ? l10n.settingsJointSafeAutoNote
                                  : l10n.settingsJointSafeSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color:
                                    _bodyProfile.shouldProtectJoints &&
                                        !_bodyProfile.preferJointSafeExercises
                                    ? colors.readinessYellow
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _bodyProfile.preferJointSafeExercises,
                        onChanged: _toggleJointSafeMode,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── 3. Entrenamiento y mesociclos ─────────────────────────────
          if (_showSection(SettingsSection.training)) ...<Widget>[
            SectionHeader(title: l10n.settingsCategoryTraining),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.scale_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.settingsWeightUnitTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.settingsWeightUnitSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<WeightUnit>(
                      segments: const <ButtonSegment<WeightUnit>>[
                        ButtonSegment<WeightUnit>(
                          value: WeightUnit.kg,
                          label: Text('kg'),
                        ),
                        ButtonSegment<WeightUnit>(
                          value: WeightUnit.lb,
                          label: Text('lb'),
                        ),
                      ],
                      selected: <WeightUnit>{_trainingPrefs.weightUnit},
                      onSelectionChanged: (selection) {
                        _setWeightUnit(selection.first);
                      },
                    ),
                  ),
                  const Divider(height: 22),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.screen_lock_portrait_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsWakelockTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              l10n.settingsWakelockSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _trainingPrefs.keepScreenAwake,
                        onChanged: _toggleKeepScreenAwake,
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.notifications_active_outlined,
                        color: colorScheme.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsRestNotifTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              l10n.settingsRestNotifSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _trainingPrefs.restTimerNotificationsEnabled,
                        onChanged: _toggleRestTimerNotifications,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.trending_up_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.settingsLoadIncrementsTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.settingsLoadIncrementsSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            MesocycleCard(
              mesocycle: _mesocycle,
              onCreateOrEdit: _editMesocycle,
              onAdvanceWeek: _advanceMesocycleWeek,
              onTogglePause: _toggleMesocyclePause,
              onRestart: _restartMesocycle,
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.self_improvement_rounded,
                    color: colors.mobilityAccent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickMobilityReminderTime,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.settingsMobilityReminderTitle,
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            _mobilityReminder.enabled
                                ? l10n.settingsMobilityReminderActive(
                                    _mobilityReminder.formattedTime,
                                  )
                                : l10n.settingsMobilityReminderInactive(
                                    _mobilityReminder.formattedTime,
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Switch(
                    value: _mobilityReminder.enabled,
                    onChanged: _toggleMobilityReminder,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // ── 4. Integraciones y Wearables ──────────────────────────────
          if (_showSection(SettingsSection.integrations)) ...<Widget>[
            SectionHeader(title: l10n.settingsCategoryIntegrations),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.health_and_safety_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsHealthConnectTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              _healthConnectEnabled
                                  ? l10n.settingsHealthConnectOn
                                  : l10n.settingsHealthConnectOff,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _healthConnectEnabled,
                        onChanged: _toggleHealthConnect,
                      ),
                    ],
                  ),
                  if (_lastSyncedBiometrics != null) ...<Widget>[
                    const SizedBox(height: 8),
                    StatusPill(
                      label: l10n.healthConnectSyncedBadge,
                      color: colors.readinessGreen,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _syncingHealthConnect
                          ? null
                          : _syncHealthConnectNow,
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: Text(
                        _syncingHealthConnect
                            ? l10n.settingsHealthConnectSyncing
                            : l10n.settingsHealthConnectSyncBtn,
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_fire_department_outlined,
                        color: colorScheme.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Macrolab', style: theme.textTheme.titleSmall),
                            Text(
                              l10n.settingsMacrolabDesc,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _exportTodayJsonForMacrolab,
                      icon: const Icon(Icons.data_object_rounded, size: 18),
                      label: Text(l10n.settingsMacrolabExportBtn),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _importProfileFromMacroLab,
                      icon: const Icon(Icons.sync_alt_rounded, size: 18),
                      label: Text(l10n.macrolabImportProfileBtn),
                    ),
                  ),
                  if (_bodyProfile.macrolabSyncedAt != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      l10n.macrolabLastSyncLabel(
                        BodyCompositionUiHelper.formatSyncTimestamp(
                          _bodyProfile.macrolabSyncedAt!,
                        ),
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Divider(height: 24),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.restaurant_menu_outlined,
                        color: colorScheme.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('ChefLab', style: theme.textTheme.titleSmall),
                            Text(
                              l10n.settingsChefLabDesc,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _launchChefLabPreview,
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(l10n.settingsChefLabBtn),
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.watch_rounded,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsWearOsTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              l10n.settingsWearOsDesc,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _checkWearOsConnection,
                      icon: const Icon(
                        Icons.bluetooth_connected_rounded,
                        size: 18,
                      ),
                      label: Text(l10n.settingsWearOsCheckBtn),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.key_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.settingsGeminiKeyTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (!_loadingKey)
                        StatusPill(
                          label: _hasSavedKey
                              ? l10n.settingsGeminiKeyConfigured
                              : l10n.settingsGeminiKeyOfflineMode,
                          color: _hasSavedKey
                              ? colors.readinessGreen
                              : colorScheme.secondary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.settingsGeminiKeyDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureKey,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.settingsGeminiKeyLabel,
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: _obscureKey
                            ? l10n.settingsGeminiShowKey
                            : l10n.settingsGeminiHideKey,
                        onPressed: () {
                          setState(() => _obscureKey = !_obscureKey);
                        },
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saveApiKey,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: Text(l10n.settingsGeminiSaveKey),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _testingApiKey ? null : _testGeminiApiKey,
                        icon: _testingApiKey
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.bolt_rounded, size: 18),
                        label: Text(
                          _testingApiKey
                              ? l10n.settingsGeminiTestingBtn
                              : l10n.settingsGeminiTestBtn,
                        ),
                      ),
                    ],
                  ),
                  if (_hasSavedKey) ...<Widget>[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _clearApiKey,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: Text(l10n.commonDelete),
                      ),
                    ),
                  ],
                  if (_geminiTestResult != null) ...<Widget>[
                    const SizedBox(height: 12),
                    _GeminiTestResultBanner(
                      result: _geminiTestResult!,
                      colors: colors,
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_modelDropdownItems.isNotEmpty)
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.settingsGeminiModelLabel,
                        border: const OutlineInputBorder(),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value:
                              _selectedGeminiModel ??
                              _modelDropdownItems.first.id,
                          items: _modelDropdownItems
                              .map(
                                (model) => DropdownMenuItem<String>(
                                  value: model.id,
                                  child: Text(
                                    model.displayName == model.id
                                        ? model.id
                                        : '${model.displayName} (${model.id})',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _onSelectGeminiModel,
                        ),
                      ),
                    )
                  else
                    Text(
                      l10n.settingsGeminiModelHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionHeader(title: l10n.settingsBackupSection),
            const SizedBox(height: 10),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.backup_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.settingsBackupSection,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.settingsBackupDesc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _backupBusy ? null : _exportFullBackupJson,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(l10n.settingsBackupExportJsonBtn),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy ? null : _restoreBackupJson,
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: Text(l10n.settingsBackupRestoreJsonBtn),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy ? null : _exportWorkoutsCsv,
                      icon: const Icon(Icons.table_chart_outlined, size: 18),
                      label: Text(l10n.settingsBackupExportCsvBtn),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy ? null : _importExternalCsv,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: Text(l10n.settingsBackupImportExternalCsvBtn),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.settingsBackupPhotosLocalNote,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.storage_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.settingsStorageTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.settingsStorageSubtitle(
                            DatabaseTables.databaseName,
                            DatabaseTables.databaseVersion,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SectionCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.medical_information_outlined,
                  color: colorScheme.onSurfaceVariant,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.medicalDisclaimerTitle,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.medicalDisclaimerBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return bodyContent;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: bodyContent,
    );
  }
}

class _RestoreBackupInputDialog extends StatefulWidget {
  const _RestoreBackupInputDialog({required this.backupService});

  final DataBackupService backupService;

  @override
  State<_RestoreBackupInputDialog> createState() =>
      _RestoreBackupInputDialogState();
}

class _RestoreBackupInputDialogState extends State<_RestoreBackupInputDialog> {
  final TextEditingController _jsonController = TextEditingController();
  String? _errorText;
  bool _pickingFile = false;

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _pickingFile = true;
      _errorText = null;
    });
    final content = await widget.backupService.pickBackupJsonFileContent();
    if (!mounted) {
      return;
    }
    setState(() => _pickingFile = false);
    if (content == null || content.trim().isEmpty) {
      return;
    }
    _jsonController.text = content;
    _validateAndSubmit();
  }

  void _validateAndSubmit() {
    final l10n = context.l10n;
    final bundle = widget.backupService.parseBackupJson(
      _jsonController.text.trim(),
    );
    if (bundle == null) {
      setState(() => _errorText = l10n.settingsBackupRestoreInvalidMsg);
      return;
    }
    Navigator.of(context).pop(bundle);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.settingsBackupRestoreDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FilledButton.icon(
              onPressed: _pickingFile ? null : _pickFile,
              icon: const Icon(Icons.folder_open_rounded, size: 18),
              label: Text(l10n.settingsBackupRestorePickFileBtn),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.settingsBackupRestoreOrPaste,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _jsonController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: '{"source": "formlab_backup", ...}',
                errorText: _errorText,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _validateAndSubmit,
          child: Text(l10n.commonContinue),
        ),
      ],
    );
  }
}

class _GeminiTestResultBanner extends StatelessWidget {
  const _GeminiTestResultBanner({required this.result, required this.colors});

  final GeminiConnectionTestResult result;
  final FormLabColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isSuccess = result.success;
    final accent = isSuccess ? colors.readinessGreen : colors.readinessRed;

    final String message;
    if (isSuccess) {
      final base = l10n.settingsGeminiTestSuccess(result.modelUsed);
      final reply = result.replyPreview?.trim();
      message = (reply != null && reply.isNotEmpty) ? '$base ($reply)' : base;
    } else if (result.missingKey) {
      message = l10n.settingsGeminiTestMissingKey;
    } else if (result.statusCode != null) {
      message = l10n.settingsGeminiTestErrorHttp(
        result.statusCode!,
        result.errorReason ?? '',
      );
    } else {
      message = l10n.settingsGeminiTestErrorNetwork(result.errorReason ?? '');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isSuccess
                ? Icons.check_circle_outline_rounded
                : Icons.error_outline_rounded,
            color: accent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
