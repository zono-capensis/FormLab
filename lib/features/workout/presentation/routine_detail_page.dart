import 'package:material_ui/material_ui.dart';

import '../../../core/ai/gemini_coach_service.dart';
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
import 'widgets/routine_exercise_tile.dart';

/// Vista de detalle de una rutina guardada organizada por días.
class RoutineDetailPage extends StatefulWidget {
  const RoutineDetailPage({
    super.key,
    required this.routine,
    this.routineRepository,
    this.exerciseRepository,
    this.sessionRepository,
    this.coachService,
    this.adaptationService = const ExerciseAdaptationService(),
  });

  final Routine routine;
  final RoutineRepository? routineRepository;
  final ExerciseRepository? exerciseRepository;
  final WorkoutSessionRepository? sessionRepository;
  final GeminiCoachService? coachService;
  final ExerciseAdaptationService adaptationService;

  @override
  State<RoutineDetailPage> createState() => _RoutineDetailPageState();
}

class _RoutineDetailPageState extends State<RoutineDetailPage> {
  late final RoutineRepository _routineRepository;
  late final ExerciseRepository _exerciseRepository;
  late final GeminiCoachService _coachService;
  late Routine _routine;
  List<Exercise> _catalog = const <Exercise>[];
  int _selectedDayIndex = 0;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _coachService = widget.coachService ?? GeminiCoachService();
    _routine = widget.routine;
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final exercises = await _exerciseRepository.getExercises();
    if (!mounted) {
      return;
    }
    setState(() => _catalog = exercises);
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
    final controller = TextEditingController(text: _routine.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Renombrar rutina'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre de la rutina',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.of(dialogContext).pop(trimmed);
                }
              },
              child: const Text('Guardar'),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar rutina'),
          content: Text(
            '¿Seguro que quieres eliminar "${_routine.name}"? Esta acción no se puede deshacer.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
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
      final resolved = item.exercise ??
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
          content: Text('${exercise.name} agregado a ${day.dayName}.'),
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
              tooltip: 'Preguntar al Coach IA',
              onPressed: () => _openAiCoach(currentDay),
              icon: const Icon(Icons.auto_awesome_outlined),
            ),
            IconButton(
              tooltip: 'Editar rutina',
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
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'rename',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.drive_file_rename_outline),
                    title: Text('Renombrar'),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline),
                    title: Text('Eliminar'),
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
                        label: _routine.goal.label,
                        color: colorScheme.primary,
                      ),
                      StatusPill(
                        label: '${_routine.daysPerWeek} días/sem',
                        color: colorScheme.secondary,
                        icon: Icons.calendar_today_outlined,
                      ),
                      StatusPill(
                        label: '~${_routine.estimatedMinutes} min',
                        color: colorScheme.secondary,
                        icon: Icons.schedule_rounded,
                      ),
                      StatusPill(
                        label: _routine.isGenerated ? 'Generada' : 'Manual',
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
            const SectionHeader(title: 'Días de entrenamiento'),
            const SizedBox(height: 10),
            if (_routine.days.isEmpty)
              SectionCard(
                child: Text(
                  'Esta rutina aún no tiene ejercicios configurados.',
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
                      label: Text('Día ${day.dayIndex}: ${day.dayName}'),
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
                      '${currentDay.exercises.length} ejercicios · ${currentDay.totalSets} series',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < currentDay.exercises.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  RoutineExerciseTile(
                    item: currentDay.exercises[i],
                    index: i,
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openAiCoach(currentDay),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: const Text('Preguntar al Coach IA'),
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
                  'Toca cualquier ejercicio para abrir su guía visual de postura y técnica.',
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
                      label: Text('Iniciar entrenamiento · ${currentDay.dayName}'),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
