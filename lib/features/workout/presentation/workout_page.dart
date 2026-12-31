import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/preferences/training_preferences_repository.dart';
import '../../../core/profile/body_composition_ui_helper.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../../core/widgets/section_card.dart';
import '../data/cardio_repository.dart';
import '../data/exercise_repository.dart';
import '../data/exercise_seed.dart';
import '../data/mesocycle_repository.dart';
import '../data/routine_repository.dart';
import '../data/workout_session_repository.dart';
import '../domain/active_workout_draft.dart';
import '../domain/cardio_session.dart';
import '../domain/exercise.dart';
import '../domain/mesocycle.dart';
import '../domain/routine.dart';
import '../domain/workout_session.dart';
import 'active_workout_screen.dart';
import 'cardio_page.dart';
import 'photo_scanner_screen.dart';
import 'preset_programs_page.dart';
import 'routine_builder_page.dart';
import 'routine_detail_page.dart';
import 'routine_generator_page.dart';
import 'widgets/mesocycle_card.dart';

/// Pestaña **Entreno**: Sesión libre, Cardio, Mis Rutinas, Generador y Catálogo.
class WorkoutPage extends StatefulWidget {
  const WorkoutPage({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.sessionRepository,
    this.cardioRepository,
    this.mesocycleRepository,
    this.userProfileRepository,
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final WorkoutSessionRepository? sessionRepository;
  final CardioRepository? cardioRepository;
  final MesocycleRepository? mesocycleRepository;
  final UserProfileRepository? userProfileRepository;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final WorkoutSessionRepository _sessionRepository;
  late final CardioRepository _cardioRepository;
  late final MesocycleRepository _mesocycleRepository;
  late final UserProfileRepository _userProfileRepository;

  int _exerciseCount = initialExerciseSeed.length;
  List<Routine> _routines = const <Routine>[];
  List<WorkoutSession> _recentWorkouts = const <WorkoutSession>[];
  List<CardioSession> _recentCardio = const <CardioSession>[];
  Mesocycle? _mesocycle;
  ActiveWorkoutDraft? _activeDraft;
  UserBodyProfile _userProfile = const UserBodyProfile();
  bool _loadingRoutines = true;

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _sessionRepository = widget.sessionRepository ?? WorkoutSessionRepository();
    _cardioRepository = widget.cardioRepository ?? CardioRepository();
    _mesocycleRepository = widget.mesocycleRepository ?? MesocycleRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait<Object?>(<Future<Object?>>[
      _exerciseRepository.countExercises(),
      _routineRepository.getRoutines(),
      _sessionRepository.getRecentSessions(limit: 5),
      _cardioRepository.getRecentCardioSessions(limit: 5),
      _mesocycleRepository.getLatestMesocycle(),
      _userProfileRepository.getProfile(),
      _sessionRepository.getActiveDraft(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _exerciseCount = results[0]! as int;
      _routines = results[1]! as List<Routine>;
      _recentWorkouts = results[2]! as List<WorkoutSession>;
      _recentCardio = results[3]! as List<CardioSession>;
      _mesocycle = results[4] as Mesocycle?;
      _userProfile = results[5]! as UserBodyProfile;
      _activeDraft = results[6] as ActiveWorkoutDraft?;
      _loadingRoutines = false;
    });
  }

  Future<void> _resumeDraft(ActiveWorkoutDraft draft) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ActiveWorkoutScreen(
          initialDraft: draft,
          sessionRepository: _sessionRepository,
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
          userProfileRepository: _userProfileRepository,
          mesocycleRepository: _mesocycleRepository,
        ),
      ),
    );
    await _loadData();
  }

  Future<void> _discardDraft(ActiveWorkoutDraft draft) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.workoutDraftTitle),
          content: Text(l10n.workoutDraftDiscardConfirm(draft.routineDayName)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.workoutDraftDiscardBtn),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await _sessionRepository.clearActiveDraft();
      await _loadData();
    }
  }

  Future<void> _createOrEditMesocycle() async {
    final result = await MesocycleConfigDialog.show(
      context,
      initial: _mesocycle,
    );
    if (result == null) {
      return;
    }
    await _mesocycleRepository.saveMesocycle(result);
    await _loadData();
  }

  Future<void> _advanceMesocycleWeek() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    await _mesocycleRepository.advanceWeek(current);
    await _loadData();
  }

  Future<void> _toggleMesocyclePause() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    await _mesocycleRepository.togglePaused(current);
    await _loadData();
  }

  Future<void> _restartMesocycle() async {
    final current = _mesocycle;
    if (current == null) {
      return;
    }
    await _mesocycleRepository.restart(current);
    await _loadData();
  }

  Future<void> _openFreeWorkout() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ActiveWorkoutScreen(
          sessionRepository: _sessionRepository,
          exerciseRepository: _exerciseRepository,
          mesocycleRepository: _mesocycleRepository,
        ),
      ),
    );
    await _loadData();
  }

  Future<void> _openCardio() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CardioPage(cardioRepository: _cardioRepository),
      ),
    );
    await _loadData();
  }

  Future<void> _openGenerator() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineGeneratorPage(
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
        ),
      ),
    );
    if (created == true) {
      await _loadData();
    }
  }

  Future<void> _openPhotoScanner() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PhotoScannerScreen(
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
          cardioRepository: _cardioRepository,
        ),
      ),
    );
    if (created == true) {
      await _loadData();
    }
  }

  Future<void> _openPresetPrograms() async {
    final activated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PresetProgramsPage(
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
          mesocycleRepository: _mesocycleRepository,
          userProfileRepository: _userProfileRepository,
        ),
      ),
    );
    if (activated == true) {
      await _loadData();
    }
  }

  Future<void> _openManualBuilder({Routine? initialRoutine}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineBuilderPage(
          initialRoutine: initialRoutine,
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
        ),
      ),
    );
    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _openRoutineDetail(Routine routine) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineDetailPage(
          routine: routine,
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
          sessionRepository: _sessionRepository,
        ),
      ),
    );
    if (changed == true) {
      await _loadData();
    }
  }

  Future<void> _renameRoutine(Routine routine) async {
    final id = routine.id;
    if (id == null) {
      return;
    }
    final l10n = context.l10n;
    final controller = TextEditingController(text: routine.name);
    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.workoutRenameRoutineTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.workoutRoutineNameLabel,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.of(dialogContext).pop(trimmed);
                }
              },
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (updatedName != null && updatedName != routine.name) {
      await _routineRepository.renameRoutine(id, updatedName);
      await _loadData();
    }
  }

  Future<void> _deleteRoutine(Routine routine) async {
    final id = routine.id;
    if (id == null) {
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.workoutDeleteRoutineTitle),
          content: Text(l10n.workoutDeleteRoutineConfirm(routine.name)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonDelete),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await _routineRepository.deleteRoutine(id);
      await _loadData();
    }
  }

  void _openCatalog({MuscleGroup? muscle}) {
    Navigator.of(context)
        .pushNamed(AppRoutes.exerciseCatalog, arguments: muscle);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Text(
          l10n.workoutEyebrow,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(l10n.workoutHeadline, style: theme.textTheme.headlineSmall),
        if (_mesocycle != null && _mesocycle!.isActive) ...<Widget>[
          const SizedBox(height: 10),
          _ActiveProgramBadge(
            mesocycle: _mesocycle!,
            onTap: _openPresetPrograms,
          ),
        ],
        if (_activeDraft != null) ...<Widget>[
          const SizedBox(height: 12),
          SectionCard(
            borderColor: colors.readinessYellow.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.restore_rounded,
                      color: colors.readinessYellow,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.workoutDraftTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.workoutDraftSubtitle(
                    _activeDraft!.routineDayName,
                    _activeDraft!.completedSetsCount,
                    _activeDraft!.entries.length,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _resumeDraft(_activeDraft!),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(l10n.workoutDraftResumeBtn),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _discardDraft(_activeDraft!),
                      child: Text(l10n.workoutDraftDiscardBtn),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (_userProfile.hasCompositionData) ...<Widget>[
          const SizedBox(height: 12),
          BodyCompositionBanner(profile: _userProfile),
        ],
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.play_circle_outline_rounded,
                title: l10n.workoutFreeTitle,
                subtitle: l10n.workoutFreeSub,
                accentColor: colors.readinessGreen,
                onTap: _openFreeWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.directions_run_rounded,
                title: l10n.workoutCardioTitle,
                subtitle: _recentCardio.isEmpty
                    ? l10n.workoutCardioSubDefault
                    : l10n.workoutCardioSubRecent(_recentCardio.length),
                accentColor: colors.cardioAccent,
                onTap: _openCardio,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.auto_awesome_rounded,
                title: l10n.workoutGenerateTitle,
                subtitle: l10n.workoutGenerateSub,
                accentColor: colorScheme.primary,
                onTap: _openGenerator,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.edit_note_rounded,
                title: l10n.workoutManualTitle,
                subtitle: l10n.workoutManualSub,
                accentColor: colorScheme.secondary,
                onTap: () => _openManualBuilder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _PresetProgramsBannerButton(onTap: _openPresetPrograms),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openPhotoScanner,
            icon: const Icon(Icons.document_scanner_outlined, size: 19),
            label: Text(l10n.workoutScanPhotoTitle),
          ),
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: l10n.workoutMyRoutinesHeader,
          trailing: _routines.isNotEmpty
              ? StatusPill(
                  label: '${_routines.length}',
                  color: colorScheme.primary,
                )
              : null,
        ),
        const SizedBox(height: 10),
        if (_loadingRoutines)
          const SectionCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            ),
          )
        else if (_routines.isEmpty)
          _EmptyRoutinesCard(
            onGenerate: _openGenerator,
            onCreateManual: () => _openManualBuilder(),
          )
        else
          Column(
            children: <Widget>[
              for (var i = 0; i < _routines.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 10),
                _SavedRoutineCard(
                  routine: _routines[i],
                  onTap: () => _openRoutineDetail(_routines[i]),
                  onRename: () => _renameRoutine(_routines[i]),
                  onEdit: () =>
                      _openManualBuilder(initialRoutine: _routines[i]),
                  onDelete: () => _deleteRoutine(_routines[i]),
                ),
              ],
            ],
          ),
        const SizedBox(height: 20),
        SectionHeader(title: l10n.mesocycleSectionTitle),
        const SizedBox(height: 10),
        MesocycleCard(
          mesocycle: _mesocycle,
          onCreateOrEdit: _createOrEditMesocycle,
          onAdvanceWeek: _advanceMesocycleWeek,
          onTogglePause: _toggleMesocyclePause,
          onRestart: _restartMesocycle,
        ),
        if (_recentWorkouts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          SectionHeader(
            title: l10n.workoutRecentSessionsHeader,
            trailing: StatusPill(
              label: '${_recentWorkouts.length}',
              color: colors.readinessGreen,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _recentWorkouts.length && i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _RecentWorkoutRow(session: _recentWorkouts[i]),
          ],
        ],
        const SizedBox(height: 20),
        SectionHeader(title: l10n.workoutCatalogHeader),
        const SizedBox(height: 10),
        _ExerciseCatalogAccessCard(
          exerciseCount: _exerciseCount,
          onOpenAll: () => _openCatalog(),
          onSelectMuscle: (muscle) => _openCatalog(muscle: muscle),
        ),
      ],
    );
  }
}

class _RecentWorkoutRow extends StatelessWidget {
  const _RecentWorkoutRow({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final minutes = (session.durationSeconds / 60).ceil();

    return ValueListenableBuilder<WeightUnit>(
      valueListenable: TrainingPreferencesRepository.weightUnitNotifier,
      builder: (context, weightUnit, _) {
        final volumeLabel = WeightUnitFormatter.formatVolume(
          session.totalVolume,
          weightUnit,
        );

        return SectionCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.readinessGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  color: colors.readinessGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      session.routineDayName,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.workoutRecentSessionMeta(
                        session.completedSetsCount,
                        volumeLabel,
                        minutes,
                        session.estimatedCalories,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickRoutineActionCard extends StatelessWidget {
  const _QuickRoutineActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accentColor.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(height: 10),
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRoutinesCard extends StatelessWidget {
  const _EmptyRoutinesCard({
    required this.onGenerate,
    required this.onCreateManual,
  });

  final VoidCallback onGenerate;
  final VoidCallback onCreateManual;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.fitness_center_rounded,
                color: colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.workoutEmptyRoutinesTitle,
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.workoutEmptyRoutinesDesc,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onGenerate,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                  label: Text(l10n.workoutGeneratePlanBtn),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: onCreateManual,
                child: Text(l10n.workoutManualShortBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedRoutineCard extends StatelessWidget {
  const _SavedRoutineCard({
    required this.routine,
    required this.onTap,
    required this.onRename,
    required this.onEdit,
    required this.onDelete,
  });

  final Routine routine;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      routine.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StatusPill(
                          label: routine.goal.localizedLabel(l10n),
                          color: colorScheme.primary,
                        ),
                        StatusPill(
                          label: l10n.commonDaysCount(routine.daysPerWeek),
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: l10n.commonApproxMin(routine.estimatedMinutes),
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: routine.isGenerated
                              ? l10n.workoutBadgeGenerated
                              : l10n.workoutBadgeManual,
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.workoutRoutineStats(
                        routine.totalExercises,
                        routine.totalSets,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'rename':
                      onRename();
                    case 'edit':
                      onEdit();
                    case 'delete':
                      onDelete();
                  }
                },
                itemBuilder: (_) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'rename',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.drive_file_rename_outline),
                      title: Text(l10n.commonRename),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.edit_outlined),
                      title: Text(l10n.commonEdit),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.delete_outline),
                      title: Text(l10n.commonDelete),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseCatalogAccessCard extends StatelessWidget {
  const _ExerciseCatalogAccessCard({
    required this.exerciseCount,
    required this.onOpenAll,
    required this.onSelectMuscle,
  });

  final int exerciseCount;
  final VoidCallback onOpenAll;
  final ValueChanged<MuscleGroup> onSelectMuscle;

  static const List<MuscleGroup> _quickMuscles = <MuscleGroup>[
    MuscleGroup.chest,
    MuscleGroup.back,
    MuscleGroup.shoulders,
    MuscleGroup.quads,
    MuscleGroup.hamstringsGlutes,
    MuscleGroup.core,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      borderColor: colorScheme.primary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.workoutCatalogTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    StatusPill(
                      label: l10n.workoutCatalogBadge(exerciseCount),
                      color: colorScheme.primary,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.workoutCatalogDesc,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickMuscles
                .map(
                  (muscle) => ActionChip(
                    label: Text(muscle.localizedLabel(l10n)),
                    onPressed: () => onSelectMuscle(muscle),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenAll,
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: Text(l10n.workoutCatalogExploreBtn),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveProgramBadge extends StatelessWidget {
  const _ActiveProgramBadge({required this.mesocycle, required this.onTap});

  final Mesocycle mesocycle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Material(
      color: colorScheme.primary.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.auto_graph_rounded,
                size: 17,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.presetProgramActiveBadge(
                    mesocycle.currentWeek,
                    mesocycle.totalWeeks,
                    mesocycle.name,
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (mesocycle.isDeloadWeek) ...<Widget>[
                const SizedBox(width: 6),
                StatusPill(
                  label: l10n.presetProgramDeloadShort,
                  color: colors.readinessYellow,
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetProgramsBannerButton extends StatelessWidget {
  const _PresetProgramsBannerButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.42)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.calendar_view_week_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.presetProgramsBtn,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.presetProgramsBtnSub,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
