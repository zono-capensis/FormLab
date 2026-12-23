import 'package:material_ui/material_ui.dart';

import '../../../core/database/models/daily_checkin.dart';
import '../../../core/ecosystem/cheflab_launcher_helper.dart';
import '../../../core/ecosystem/ecosystem_sync_service.dart';
import '../../../core/ecosystem/health_connect_readiness_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../../mobility/data/mobility_repository.dart';
import '../../mobility/data/mobility_seed.dart';
import '../../mobility/domain/mobility_routine.dart';
import '../../mobility/presentation/mobility_player_screen.dart';
import '../../workout/data/routine_repository.dart';
import '../../workout/domain/routine.dart';
import '../../workout/presentation/active_workout_screen.dart';
import '../../workout/presentation/cardio_page.dart';
import '../../workout/presentation/routine_detail_page.dart';
import '../../workout/presentation/routine_generator_page.dart';
import '../data/daily_checkin_repository.dart';
import '../domain/readiness_calculator_service.dart';
import 'widgets/checkin_modal_sheet.dart';
import 'widgets/morning_checkin_card.dart';
import 'widgets/readiness_card.dart';

/// Pestaña **Hoy**: dashboard diario con readiness, check-in y accesos directos.
class TodayPage extends StatefulWidget {
  const TodayPage({
    super.key,
    this.checkinRepository,
    this.routineRepository,
    this.mobilityRepository,
    this.ecosystemService,
    this.healthConnectService,
    this.calculator = const ReadinessCalculatorService(),
  });

  final DailyCheckinRepository? checkinRepository;
  final RoutineRepository? routineRepository;
  final MobilityRepository? mobilityRepository;
  final EcosystemSyncService? ecosystemService;
  final HealthConnectReadinessService? healthConnectService;
  final ReadinessCalculatorService calculator;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final DailyCheckinRepository _checkinRepository;
  late final RoutineRepository _routineRepository;
  late final MobilityRepository _mobilityRepository;
  late final EcosystemSyncService _ecosystemService;
  late final HealthConnectReadinessService _healthConnectService;

  DailyCheckin? _todayCheckin;
  HealthConnectBiometrics? _healthBiometrics;
  Routine? _primaryRoutine;
  List<MobilityRoutine> _mobilityRoutines = initialMobilitySeed;
  int _todayBurnedCalories = 0;

  @override
  void initState() {
    super.initState();
    _checkinRepository = widget.checkinRepository ?? DailyCheckinRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _mobilityRepository = widget.mobilityRepository ?? MobilityRepository();
    _ecosystemService = widget.ecosystemService ?? EcosystemSyncService();
    _healthConnectService =
        widget.healthConnectService ?? HealthConnectReadinessService();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final results = await Future.wait<Object?>(<Future<Object?>>[
      _checkinRepository.getTodayCheckin(),
      _routineRepository.getRoutines(),
      _mobilityRepository.getRoutines(),
      _ecosystemService.buildDailyExport(),
      _ecosystemService.isHealthConnectEnabled(),
    ]);
    if (!mounted) {
      return;
    }
    final routines = results[1]! as List<Routine>;
    final mobility = results[2]! as List<MobilityRoutine>;
    final todayExport = results[3]! as MacrolabDailyExport;
    final healthConnectEnabled = results[4]! as bool;

    HealthConnectBiometrics? syncedBiometrics;
    if (healthConnectEnabled || widget.healthConnectService != null) {
      final hcResult = await _healthConnectService.fetchLatestBiometrics(
        requestPermissions: false,
      );
      if (hcResult.isSynced) {
        syncedBiometrics = hcResult.biometrics;
      }
    }
    if (!mounted) {
      return;
    }

    setState(() {
      _todayCheckin = results[0] as DailyCheckin?;
      _healthBiometrics = syncedBiometrics;
      _primaryRoutine = routines.isNotEmpty ? routines.first : null;
      if (mobility.isNotEmpty) {
        _mobilityRoutines = mobility;
      }
      _todayBurnedCalories = todayExport.caloriasEstimadas;
    });
  }

  Future<void> _openCheckinSheet() async {
    final result = await CheckinModalSheet.show(
      context,
      initialCheckin: _todayCheckin,
      healthBiometrics: _healthBiometrics,
    );
    if (result == null || !mounted) {
      return;
    }
    await _checkinRepository.saveCheckin(result);
    if (!mounted) {
      return;
    }
    setState(() {
      _todayCheckin = result;
    });
  }

  MobilityRoutine get _recommendedMobility {
    final preferredId = widget.calculator.recommendedMobilityRoutineId(
      soreMuscles: _todayCheckin?.soreMuscles ?? const <String>[],
      level: _todayCheckin?.readinessStatus ?? ReadinessLevel.pending,
    );
    for (final routine in _mobilityRoutines) {
      if (routine.id == preferredId) {
        return routine;
      }
    }
    return _mobilityRoutines.first;
  }

  RoutineDay? get _suggestedRoutineDay {
    final routine = _primaryRoutine;
    if (routine == null || routine.days.isEmpty) {
      return null;
    }
    final index = (DateTime.now().weekday - 1) % routine.days.length;
    return routine.days[index];
  }

  Future<void> _openTodayWorkout() async {
    final isLowReadiness =
        _todayCheckin?.readinessStatus == ReadinessLevel.low;
    if (isLowReadiness) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const CardioPage()),
      );
      return;
    }

    final routine = _primaryRoutine;
    final day = _suggestedRoutineDay;
    if (routine != null && day != null) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ActiveWorkoutScreen(
            routine: routine,
            routineDay: day,
            routineRepository: _routineRepository,
          ),
        ),
      );
      await _loadDashboard();
      return;
    }

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineGeneratorPage(
          routineRepository: _routineRepository,
        ),
      ),
    );
    if (created == true) {
      await _loadDashboard();
    }
  }

  Future<void> _openRoutineOverview() async {
    final routine = _primaryRoutine;
    if (routine == null) {
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineDetailPage(
          routine: routine,
          routineRepository: _routineRepository,
        ),
      ),
    );
    await _loadDashboard();
  }

  Future<void> _startRecommendedMobility() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MobilityPlayerScreen(
          routine: _recommendedMobility,
          repository: _mobilityRepository,
        ),
      ),
    );
  }

  Future<void> _openChefLabPostWorkout() async {
    await launchChefLabWithFeedback(
      context,
      service: _ecosystemService,
      caloriesBurned: _todayBurnedCalories > 0 ? _todayBurnedCalories : 350,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final isLowReadiness =
        _todayCheckin?.readinessStatus == ReadinessLevel.low;
    final routine = _primaryRoutine;
    final suggestedDay = _suggestedRoutineDay;
    final recommendedMobility = _recommendedMobility;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        _DailyGreetingBanner(theme: theme),
        const SizedBox(height: 16),
        ReadinessCard.fromCheckin(
          _todayCheckin,
          calculator: widget.calculator,
        ),
        const SizedBox(height: 16),
        MorningCheckinCard(
          checkin: _todayCheckin,
          healthBiometrics: _healthBiometrics,
          onStartCheckin: _openCheckinSheet,
        ),
        const SizedBox(height: 20),
        SectionHeader(title: l10n.todayQuickActionsHeader),
        const SizedBox(height: 10),
        SectionCard(
          borderColor: (isLowReadiness
                  ? colors.cardioAccent
                  : colorScheme.primary)
              .withValues(alpha: 0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: (isLowReadiness
                              ? colors.cardioAccent
                              : colorScheme.primary)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isLowReadiness
                          ? Icons.directions_run_rounded
                          : Icons.fitness_center_rounded,
                      color: isLowReadiness
                          ? colors.cardioAccent
                          : colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          isLowReadiness
                              ? l10n.todayCardioRecommendedTitle
                              : routine != null
                                  ? '${routine.name} · ${suggestedDay?.dayName ?? ''}'
                                  : l10n.todayConfigureRoutineTitle,
                          style: theme.textTheme.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isLowReadiness
                              ? l10n.todayCardioRecommendedDesc
                              : routine != null
                                  ? l10n.todayRoutineSummary(
                                      suggestedDay?.exercises.length ?? 0,
                                      routine.estimatedMinutes,
                                    )
                                  : l10n.todayConfigureRoutineDesc,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _openTodayWorkout,
                      icon: Icon(
                        isLowReadiness
                            ? Icons.directions_run_rounded
                            : routine != null
                                ? Icons.play_arrow_rounded
                                : Icons.auto_awesome_outlined,
                        size: 18,
                      ),
                      label: Text(
                        isLowReadiness
                            ? l10n.todayCardioRecommendedBtn
                            : routine != null
                                ? l10n.todayStartSessionBtn
                                : l10n.todayGenerateOfflineBtn,
                      ),
                    ),
                  ),
                  if (routine != null) ...<Widget>[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _openRoutineOverview,
                      child: Text(l10n.commonView),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          borderColor: colors.mobilityAccent.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.mobilityAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.self_improvement_rounded,
                      color: colors.mobilityAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          recommendedMobility.name,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.todayMobilitySummary(
                            recommendedMobility.estimatedMinutes,
                            recommendedMobility.steps.length,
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
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _startRecommendedMobility,
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                  label: Text(l10n.todayStartMobilityBtn),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.restaurant_menu_outlined,
                      color: colorScheme.secondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.todayChefLabTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _todayBurnedCalories > 0
                              ? l10n.todayChefLabDescActive(
                                  _todayBurnedCalories,
                                )
                              : l10n.todayChefLabDescDefault,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openChefLabPostWorkout,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(l10n.settingsChefLabBtn),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyGreetingBanner extends StatelessWidget {
  const _DailyGreetingBanner({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = theme.colorScheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.todayEyebrow,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.todayHeadline,
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
