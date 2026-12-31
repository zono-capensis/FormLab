import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ai/ai_settings_repository.dart';
import '../../../core/ai/gemini_coach_service.dart';
import '../../../core/ai/weekly_analysis_cache_repository.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/preferences/training_preferences_repository.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../../core/widgets/section_card.dart';
import '../../settings/presentation/settings_page.dart';
import '../../workout/data/exercise_seed.dart';
import '../../workout/domain/exercise.dart';
import '../data/body_tracking_repository.dart';
import '../data/progress_repository.dart';
import '../domain/body_measurement.dart';
import '../domain/muscle_recovery_service.dart';
import '../domain/progress_analytics.dart';
import '../domain/weekly_training_summary.dart';
import 'widgets/body_recovery_map_widget.dart';
import 'widgets/body_tracking_section.dart';
import 'widgets/exercise_progression_chart.dart';
import 'widgets/muscle_distribution_card.dart';
import 'widgets/sleep_performance_card.dart';
import 'widgets/weekly_ai_analysis_card.dart';
import 'widgets/weekly_volume_chart.dart';

typedef ProgressPhotoSourcePicker = Future<String?> Function(
  ImageSource source,
);

/// Pestaña **Progreso**: KPIs, volumen semanal, 1RM/PRs y sueño vs. rendimiento.
class ProgressPage extends StatefulWidget {
  const ProgressPage({
    super.key,
    this.repository,
    this.userProfileRepository,
    this.bodyTrackingRepository,
    this.aiSettingsRepository,
    this.geminiCoachService,
    this.weeklyAnalysisCacheRepository,
    this.weeklySummaryBuilder = const WeeklyTrainingSummaryBuilder(),
    this.photoPathPicker,
    this.onOpenAiSettings,
    this.recoveryService = const MuscleRecoveryService(),
    this.now,
  });

  final ProgressRepository? repository;
  final UserProfileRepository? userProfileRepository;
  final BodyTrackingRepository? bodyTrackingRepository;
  final AiSettingsRepository? aiSettingsRepository;
  final GeminiCoachService? geminiCoachService;
  final WeeklyAnalysisCacheRepository? weeklyAnalysisCacheRepository;
  final WeeklyTrainingSummaryBuilder weeklySummaryBuilder;
  final ProgressPhotoSourcePicker? photoPathPicker;
  final VoidCallback? onOpenAiSettings;
  final MuscleRecoveryService recoveryService;
  final DateTime? now;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  late final ProgressRepository _repository;
  late final UserProfileRepository _userProfileRepository;
  late final BodyTrackingRepository _bodyTrackingRepository;
  late final AiSettingsRepository _aiSettingsRepository;
  late final WeeklyAnalysisCacheRepository _weeklyAnalysisCacheRepository;
  GeminiCoachService? _geminiCoachService;
  final ImagePicker _imagePicker = ImagePicker();

  ProgressTimeRange _selectedRange = ProgressTimeRange.days30;
  ProgressDataset _dataset = const ProgressDataset(
    workoutSessions: <Never>[],
    cardioSessions: <Never>[],
    checkins: <Never>[],
    mobilityLogs: <Never>[],
    catalog: initialExerciseSeed,
  );
  UserBodyProfile _userProfile = const UserBodyProfile();
  List<BodyMeasurement> _measurements = const <BodyMeasurement>[];
  List<ProgressPhoto> _photos = const <ProgressPhoto>[];
  Exercise? _selectedExercise;
  bool _hasGeminiApiKey = false;
  WeeklyAiAnalysis? _cachedWeeklyAnalysis;
  bool _generatingWeeklyAnalysis = false;
  String? _weeklyAnalysisError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ProgressRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _bodyTrackingRepository =
        widget.bodyTrackingRepository ?? BodyTrackingRepository();
    _aiSettingsRepository =
        widget.aiSettingsRepository ?? AiSettingsRepository();
    _geminiCoachService = widget.geminiCoachService;
    _weeklyAnalysisCacheRepository =
        widget.weeklyAnalysisCacheRepository ?? WeeklyAnalysisCacheRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final dataset = await _repository.loadDataset();
    final profile = await _userProfileRepository.getProfile();
    final measurements = await _bodyTrackingRepository.getMeasurements();
    final photos = await _bodyTrackingRepository.getPhotos();
    if (!mounted) {
      return;
    }

    final snapshot = _repository.analyticsService.buildSnapshot(
      range: _selectedRange,
      workoutSessions: dataset.workoutSessions,
      cardioSessions: dataset.cardioSessions,
      checkins: dataset.checkins,
      mobilityLogs: dataset.mobilityLogs,
      catalog: dataset.catalog,
      now: widget.now,
    );

    setState(() {
      _dataset = dataset;
      _userProfile = profile;
      _measurements = measurements;
      _photos = photos;
      _selectedExercise ??= _pickInitialExercise(
        dataset.catalog,
        snapshot.exerciseHistoryCounts,
      );
      _isLoading = false;
    });

    // Carga no bloqueante de API key cifrada y caché local de análisis IA.
    _loadAiState();
  }

  Future<void> _loadAiState() async {
    final hasApiKey = await _aiSettingsRepository.hasGeminiApiKey();
    final cachedAnalysis = await _weeklyAnalysisCacheRepository
        .loadCachedAnalysis();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasGeminiApiKey = hasApiKey;
      _cachedWeeklyAnalysis = cachedAnalysis;
    });
  }

  Future<void> _openAiSettings() async {
    if (widget.onOpenAiSettings != null) {
      widget.onOpenAiSettings!();
      return;
    }
    await Navigator.of(context)
        .pushNamed(AppRoutes.settings, arguments: SettingsSection.integrations);
    if (mounted) {
      await _loadData();
    }
  }

  Future<void> _generateWeeklyAnalysis(
    WeeklyTrainingSummary summary,
    String languageCode,
  ) async {
    if (_generatingWeeklyAnalysis) {
      return;
    }
    setState(() {
      _generatingWeeklyAnalysis = true;
      _weeklyAnalysisError = null;
    });

    final coachService = _geminiCoachService ??= GeminiCoachService(
      settingsRepository: _aiSettingsRepository,
    );
    final result = await coachService.generateWeeklyAnalysis(
      summary,
      locale: languageCode,
      now: widget.now,
    );
    if (!mounted) {
      return;
    }

    if (result.success && result.analysis != null) {
      await _weeklyAnalysisCacheRepository.saveAnalysis(result.analysis!);
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedWeeklyAnalysis = result.analysis;
        _generatingWeeklyAnalysis = false;
        _weeklyAnalysisError = null;
      });
      return;
    }

    setState(() {
      _generatingWeeklyAnalysis = false;
      _hasGeminiApiKey = !result.missingApiKey;
      _weeklyAnalysisError = result.errorReason;
    });
  }

  Future<void> _addMeasurement(BodyMeasurement measurement) async {
    await _bodyTrackingRepository.saveMeasurement(measurement);
    final updated = await _bodyTrackingRepository.getMeasurements();
    if (!mounted) {
      return;
    }
    setState(() => _measurements = updated);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.bodyMeasurementSavedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _deleteMeasurement(BodyMeasurement measurement) async {
    if (measurement.id == null) {
      return;
    }
    await _bodyTrackingRepository.deleteMeasurement(measurement.id!);
    final updated = await _bodyTrackingRepository.getMeasurements();
    if (!mounted) {
      return;
    }
    setState(() => _measurements = updated);
  }

  Future<void> _importPrivatePhoto(
    ImageSource source,
    ProgressPhotoAngle angle,
  ) async {
    try {
      final String? sourcePath;
      if (widget.photoPathPicker != null) {
        sourcePath = await widget.photoPathPicker!(source);
      } else {
        final picked = await _imagePicker.pickImage(
          source: source,
          imageQuality: 88,
        );
        sourcePath = picked?.path;
      }

      if (sourcePath == null || sourcePath.isEmpty || !mounted) {
        return;
      }
      await _bodyTrackingRepository.importPrivatePhoto(
        sourceImagePath: sourcePath,
        angle: angle,
        recordedAt: widget.now ?? DateTime.now(),
      );
      final updated = await _bodyTrackingRepository.getPhotos();
      if (!mounted) {
        return;
      }
      setState(() => _photos = updated);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.bodyPhotoSavedMsg),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } on PlatformException catch (e, st) {
      logAppError('ProgressPage._importPrivatePhoto.PlatformException', e, st);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.bodyPhotoPermissionError),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e, st) {
      logAppError('ProgressPage._importPrivatePhoto', e, st);
    }
  }

  Future<void> _deletePrivatePhoto(ProgressPhoto photo) async {
    await _bodyTrackingRepository.deletePhoto(photo);
    final updated = await _bodyTrackingRepository.getPhotos();
    if (!mounted) {
      return;
    }
    setState(() => _photos = updated);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.bodyPhotoDeletedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Exercise _pickInitialExercise(
    List<Exercise> catalog,
    Map<String, int> counts,
  ) {
    if (catalog.isEmpty) {
      return initialExerciseSeed.first;
    }
    Exercise best = catalog.first;
    var bestCount = counts[best.id] ?? 0;
    for (final ex in catalog) {
      final count = counts[ex.id] ?? 0;
      if (count > bestCount) {
        best = ex;
        bestCount = count;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final snapshot = _repository.analyticsService.buildSnapshot(
      range: _selectedRange,
      workoutSessions: _dataset.workoutSessions,
      cardioSessions: _dataset.cardioSessions,
      checkins: _dataset.checkins,
      mobilityLogs: _dataset.mobilityLogs,
      catalog: _dataset.catalog,
      now: widget.now,
    );

    final activeExercise =
        _selectedExercise ??
        _pickInitialExercise(_dataset.catalog, snapshot.exerciseHistoryCounts);
    final exerciseReport = _repository.analyticsService
        .buildExerciseProgression(
          exercise: activeExercise,
          workoutSessions: _dataset.workoutSessions,
          range: _selectedRange,
          now: widget.now,
        );

    final recoveryReport = widget.recoveryService.calculate(
      workoutSessions: _dataset.workoutSessions,
      catalog: _dataset.catalog,
      recentCheckins: _dataset.checkins,
      now: widget.now,
    );

    final summary = snapshot.summary;
    final rangeLabel = _selectedRange.localizedLabel(l10n);

    return ValueListenableBuilder<WeightUnit>(
      valueListenable: TrainingPreferencesRepository.weightUnitNotifier,
      builder: (context, weightUnit, _) {
        final langCode = Localizations.localeOf(context).languageCode;
        final weeklyAiSummary = widget.weeklySummaryBuilder.build(
          workoutSessions: _dataset.workoutSessions,
          cardioSessions: _dataset.cardioSessions,
          checkins: _dataset.checkins,
          mobilityLogs: _dataset.mobilityLogs,
          catalog: _dataset.catalog,
          routines: _dataset.routines,
          activeMesocycle: _dataset.activeMesocycle,
          weightUnit: weightUnit,
          languageCode: langCode,
          now: widget.now,
        );

        return RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.progressEyebrow,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.progressHeadline,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.progressRefreshTooltip,
                    onPressed: _loadData,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ProgressTimeRange>(
                  segments: ProgressTimeRange.values
                      .map(
                        (range) => ButtonSegment<ProgressTimeRange>(
                          value: range,
                          label: Text(range.localizedLabel(l10n)),
                        ),
                      )
                      .toList(growable: false),
                  selected: <ProgressTimeRange>{_selectedRange},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedRange = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...<Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.fitness_center_rounded,
                        accentColor: colorScheme.primary,
                        label: l10n.progressKpiWorkouts,
                        value: '${summary.strengthSessions}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.bar_chart_rounded,
                        accentColor: colorScheme.secondary,
                        label: l10n.progressKpiVolume,
                        value:
                            '${WeeklyVolumeChartCard.formatCompactVolume(summary.totalVolumeKg, unit: weightUnit)} ${weightUnit.label}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.directions_run_rounded,
                        accentColor: colors.cardioAccent,
                        label: l10n.progressKpiCardio,
                        value: l10n.commonMinCount(summary.cardioMinutes),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.local_fire_department_outlined,
                        accentColor: colors.readinessGreen,
                        label: l10n.progressKpiStreak,
                        value: l10n.progressStreakDays(
                          summary.currentStreakDays,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ConsistencyStripCard(
                  last7: snapshot.last7DaysSummary,
                  last30: snapshot.last30DaysSummary,
                ),
                const SizedBox(height: 16),
                WeeklyVolumeChartCard(
                  points: snapshot.weeklyVolume,
                  rangeLabel: rangeLabel,
                  weightUnit: weightUnit,
                ),
                const SizedBox(height: 16),
                BodyRecoveryMapWidget(
                  report: recoveryReport,
                  lowImpactMode: _userProfile.shouldProtectJoints,
                ),
                const SizedBox(height: 16),
                MuscleDistributionCard(
                  breakdown: snapshot.muscleBreakdown,
                  rangeLabel: rangeLabel,
                  weightUnit: weightUnit,
                ),
                const SizedBox(height: 16),
                ExerciseProgressionCard(
                  catalog: snapshot.catalog,
                  exerciseHistoryCounts: snapshot.exerciseHistoryCounts,
                  selectedExercise: activeExercise,
                  report: exerciseReport,
                  weightUnit: weightUnit,
                  onSelectExercise: (exercise) {
                    setState(() => _selectedExercise = exercise);
                  },
                ),
                const SizedBox(height: 16),
                SleepPerformanceCard(
                  correlation: snapshot.sleepCorrelation,
                  weightUnit: weightUnit,
                ),
                const SizedBox(height: 16),
                BodyTrackingSection(
                  measurements: _measurements,
                  photos: _photos,
                  weightUnit: weightUnit,
                  onAddMeasurement: _addMeasurement,
                  onDeleteMeasurement: _deleteMeasurement,
                  onImportPhoto: _importPrivatePhoto,
                  onDeletePhoto: _deletePrivatePhoto,
                ),
                const SizedBox(height: 16),
                WeeklyAiAnalysisCard(
                  hasApiKey: _hasGeminiApiKey,
                  summary: weeklyAiSummary,
                  cachedAnalysis: _cachedWeeklyAnalysis,
                  isGenerating: _generatingWeeklyAnalysis,
                  errorReason: _weeklyAnalysisError,
                  onGenerate: () =>
                      _generateWeeklyAnalysis(weeklyAiSummary, langCode),
                  onOpenAiSettings: _openAiSettings,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.accentColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color accentColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 19, color: accentColor),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyStripCard extends StatelessWidget {
  const _ConsistencyStripCard({required this.last7, required this.last30});

  final ConsistencySummary last7;
  final ConsistencySummary last30;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.progressConsistencyTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              StatusPill(
                label: l10n.progressConsistencyStrength(
                  last7.strengthSessions,
                  last30.strengthSessions,
                ),
                color: colorScheme.primary,
              ),
              StatusPill(
                label: l10n.progressConsistencyCardio(
                  last7.cardioMinutes,
                  last30.cardioMinutes,
                ),
                color: colors.cardioAccent,
              ),
              StatusPill(
                label: l10n.progressConsistencyMobility(
                  last7.mobilityMinutes,
                  last30.mobilityMinutes,
                ),
                color: colors.mobilityAccent,
              ),
              StatusPill(
                label: l10n.progressConsistencyCheckins(
                  last7.checkinDays,
                  last30.checkinDays,
                ),
                color: colors.readinessGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
