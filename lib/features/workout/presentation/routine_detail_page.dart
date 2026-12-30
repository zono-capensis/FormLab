import 'package:material_ui/material_ui.dart';

import '../../../core/ai/gemini_coach_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../data/workout_session_repository.dart';
import '../domain/exercise.dart';
import '../domain/exercise_adaptation_service.dart';
import '../domain/routine.dart';
import 'active_workout_screen.dart';
import 'routine_builder_page.dart';
import 'widgets/ai_coach_sheet.dart';
import 'widgets/complementary_suggestions_card.dart';
import 'widgets/exercise_swap_sheet.dart';
import 'widgets/routine_exercise_tile.dart';

/// Vista de detalle de una rutina guardada organizada por días.
class RoutineDetailPage extends StatefulWidget {
  const RoutineDetailPage({
    super.key,
    required this.routine,
    this.routineRepository,
    this.exerciseRepository,
    this.sessionRepository,
    this.userProfileRepository,
    this.coachService,
    this.adaptationService = const ExerciseAdaptationService(),
  });

  final Routine routine;
  final RoutineRepository? routineRepository;
  final ExerciseRepository? exerciseRepository;
  final WorkoutSessionRepository? sessionRepository;
  final UserProfileRepository? userProfileRepository;
  final GeminiCoachService? coachService;
  final ExerciseAdaptationService adaptationService;

  @override
  State<RoutineDetailPage> createState() => _RoutineDetailPageState();
}

class _RoutineDetailPageState extends State<RoutineDetailPage> {
  late final RoutineRepository _routineRepository;
  late final ExerciseRepository _exerciseRepository;
  late final UserProfileRepository _userProfileRepository;
  late final GeminiCoachService _coachService;
  late Routine _routine;
  List<Exercise> _catalog = const <Exercise>[];
  UserBodyProfile _userProfile = const UserBodyProfile();
  int _selectedDayIndex = 0;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _coachService = widget.coachService ?? GeminiCoachService();
    _routine = widget.routine;
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final exercises = await _exerciseRepository.getExercises();
    final profile = await _userProfileRepository.getProfile();
    if (!mounted) {
      return;
    }
    setState(() {
      _catalog = exercises;
      _userProfile = profile;
    });
  }

  Future<void> _swapExerciseInDay(RoutineDay day, RoutineExercise item) async {
    final routineId = _routine.id;
    if (routineId == null || _catalog.isEmpty) {
      return;
    }
    final currentExercise =
        item.exercise ??
        _catalog.where((e) => e.id == item.exerciseId).firstOrNull;
    if (currentExercise == null) {
      return;
    }
    final excluded = day.exercises.map((e) => e.exerciseId).toSet();
    final result = await ExerciseSwapSheet.show(
      context,
      currentExercise: currentExercise,
      catalog: _catalog,
      excludeExerciseIds: excluded,
      canUpdateRoutine: false,
      jointSafeMode: _userProfile.shouldProtectJoints,
      recommendationStrategy: _userProfile.compositionAssessment.strategy,
      bodyProfile: _userProfile,
      coachService: _coachService,
    );
    if (result == null || !mounted) {
      return;
    }
    await _routineRepository.replaceRoutineExercise(
      routineId: routineId,
      dayIndex: day.dayIndex,
      oldExerciseId: item.exerciseId,
      newExercise: result.replacement,
    );
    _hasChanges = true;
    await _reloadRoutine();
  }

  Future<void> _reloadRoutine() async {
    final id = _routine.id;
    if (id == null) {
      return;
    }
    final refreshed = await _routineRepository.getRoutineById(id);
    if (!mounted || refreshed == null) {
      return;
    }
    setState(() {
      _routine = refreshed;
      if (_selectedDayIndex >= _routine.days.length) {
        _selectedDayIndex = 0;
      }
    });
  }

  Future<void> _renameRoutine() async {
    final id = _routine.id;
    if (id == null) {
      return;
    }
    final l10n = context.l10n;
    final controller = TextEditingController(text: _routine.name);
    final newName = await showDialog<String>(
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

    if (newName == null || newName == _routine.name) {
      return;
    }
    await _routineRepository.renameRoutine(id, newName);
    _hasChanges = true;
    if (!mounted) {
      return;
    }
    setState(() {
      _routine = _routine.copyWith(name: newName);
    });
  }

  Future<void> _editRoutine() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RoutineBuilderPage(
          initialRoutine: _routine,
          routineRepository: _routineRepository,
          exerciseRepository: widget.exerciseRepository,
        ),
      ),
    );
    if (updated == true) {
      _hasChanges = true;
      await _reloadRoutine();
    }
  }

  Future<void> _deleteRoutine() async {
    final id = _routine.id;
    if (id == null) {
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.workoutDeleteRoutineTitle),
          content: Text(l10n.workoutDeleteRoutineConfirmDetail(_routine.name)),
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

    if (confirmed != true) {
      return;
    }
    await _routineRepository.deleteRoutine(id);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _startActiveWorkout(RoutineDay day) async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ActiveWorkoutScreen(
          routine: _routine,
          routineDay: day,
          sessionRepository: widget.sessionRepository,
          exerciseRepository: _exerciseRepository,
          routineRepository: _routineRepository,
          coachService: _coachService,
        ),
      ),
    );
    if (completed == true) {
      _hasChanges = true;
    }
    await _reloadRoutine();
  }

  List<Exercise> _resolvedExercisesForDay(RoutineDay day) {
    final list = <Exercise>[];
    for (final item in day.exercises) {
      final resolved =
          item.exercise ??
          _catalog.where((e) => e.id == item.exerciseId).firstOrNull;
      if (resolved != null) {
        list.add(resolved);
      }
    }
    return list;
  }

  Future<void> _addComplementaryToDay(RoutineDay day, Exercise exercise) async {
    final routineId = _routine.id;
    if (routineId == null) {
      return;
    }
    await _routineRepository.appendRoutineExercise(
      routineId: routineId,
      dayIndex: day.dayIndex,
      dayName: day.dayName,
      exercise: exercise,
    );
    _hasChanges = true;
    await _reloadRoutine();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.routineDetailComplementaryAdded(
              exercise.name,
              day.dayName,
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openAiCoach(RoutineDay? currentDay) {
    final worked = currentDay != null
        ? _resolvedExercisesForDay(currentDay)
        : const <Exercise>[];
    return AiCoachSheet.show(
      context,
      sessionTitle: currentDay != null
          ? '${_routine.name} · ${currentDay.dayName}'
          : _routine.name,
      currentExercises: worked,
      catalog: _catalog,
      coachService: _coachService,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentDay = _routine.days.isNotEmpty
        ? _routine.days[_selectedDayIndex.clamp(0, _routine.days.length - 1)]
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanges);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_routine.name),
          actions: <Widget>[
            IconButton(
              tooltip: l10n.activeWorkoutAskCoachTooltip,
              onPressed: () => _openAiCoach(currentDay),
              icon: const Icon(Icons.auto_awesome_outlined),
            ),
            IconButton(
              tooltip: l10n.routineDetailEditTooltip,
              onPressed: _editRoutine,
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'rename':
                    _renameRoutine();
                  case 'delete':
                    _deleteRoutine();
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
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: <Widget>[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      StatusPill(
                        label: _routine.goal.localizedLabel(l10n),
                        color: colorScheme.primary,
                      ),
                      StatusPill(
                        label: l10n.routineDetailDaysPerWeek(
                          _routine.daysPerWeek,
                        ),
                        color: colorScheme.secondary,
                        icon: Icons.calendar_today_outlined,
                      ),
                      StatusPill(
                        label: l10n.commonApproxMin(_routine.estimatedMinutes),
                        color: colorScheme.secondary,
                        icon: Icons.schedule_rounded,
                      ),
                      StatusPill(
                        label: _routine.isGenerated
                            ? l10n.workoutBadgeGenerated
                            : l10n.workoutBadgeManual,
                        color: colorScheme.primary,
                        icon: _routine.isGenerated
                            ? Icons.auto_awesome_outlined
                            : Icons.tune_rounded,
                      ),
                    ],
                  ),
                  if (_routine.description.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      _routine.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            SectionHeader(title: l10n.routineDetailDaysHeader),
            const SizedBox(height: 10),
            if (_routine.days.isEmpty)
              SectionCard(
                child: Text(
                  l10n.routineDetailEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...<Widget>[
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _routine.days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final day = _routine.days[index];
                    return ChoiceChip(
                      label: Text(
                        l10n.routineDetailDayLabel(day.dayIndex, day.dayName),
                      ),
                      selected: index == _selectedDayIndex,
                      onSelected: (_) {
                        setState(() => _selectedDayIndex = index);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (currentDay != null) ...<Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      currentDay.dayName,
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      l10n.routineDetailDayMeta(
                        currentDay.exercises.length,
                        currentDay.totalSets,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (
                  var i = 0;
                  i < currentDay.exercises.length;
                  i++
                ) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  RoutineExerciseTile(
                    item: currentDay.exercises[i],
                    index: i,
                    trailing: _routine.id != null && _catalog.isNotEmpty
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: l10n.activeWorkoutSwapBtn,
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _swapExerciseInDay(
                                  currentDay,
                                  currentDay.exercises[i],
                                ),
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 20,
                                ),
                              ),
                              Icon(
                                Icons.info_outline_rounded,
                                size: 20,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          )
                        : null,
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openAiCoach(currentDay),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: Text(l10n.coachSubmitBtn),
                  ),
                ),
                if (_catalog.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  ComplementarySuggestionsCard(
                    suggestions: widget.adaptationService
                        .suggestComplementaryExercises(
                          workedExercises: _resolvedExercisesForDay(currentDay),
                          catalog: _catalog,
                        ),
                    onAdd: (exercise) =>
                        _addComplementaryToDay(currentDay, exercise),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  l10n.routineDetailTapHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ],
        ),
        bottomNavigationBar: currentDay != null
            ? Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _startActiveWorkout(currentDay),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        l10n.routineDetailStartBtn(currentDay.dayName),
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
