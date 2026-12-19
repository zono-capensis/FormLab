import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../domain/routine.dart';
import '../domain/routine_generator_service.dart';
import 'widgets/exercise_picker_sheet.dart';
import 'widgets/routine_exercise_tile.dart';

/// Constructor manual de rutinas: crea o edita días, ejercicios, series y orden.
class RoutineBuilderPage extends StatefulWidget {
  const RoutineBuilderPage({
    super.key,
    this.initialRoutine,
    this.routineRepository,
    this.exerciseRepository,
  });

  final Routine? initialRoutine;
  final RoutineRepository? routineRepository;
  final ExerciseRepository? exerciseRepository;

  @override
  State<RoutineBuilderPage> createState() => _RoutineBuilderPageState();
}

class _RoutineBuilderPageState extends State<RoutineBuilderPage> {
  late final RoutineRepository _routineRepository;
  late final ExerciseRepository _exerciseRepository;

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _dayNameController;

  late RoutineGoal _goal;
  late int _estimatedMinutes;
  late List<_EditableDay> _days;
  int _selectedDayIndex = 0;
  bool _isSaving = false;

  bool get _isEditing => widget.initialRoutine?.id != null;

  @override
  void initState() {
    super.initState();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();

    final initial = widget.initialRoutine;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _descriptionController = TextEditingController(
      text: initial?.description ?? '',
    );
    _goal = initial?.goal ?? RoutineGoal.hypertrophy;
    _estimatedMinutes = initial?.estimatedMinutes ?? 60;

    if (initial != null && initial.days.isNotEmpty) {
      _days = initial.days
          .map(
            (day) => _EditableDay(
              name: day.dayName,
              exercises: List<RoutineExercise>.from(day.exercises),
            ),
          )
          .toList();
    } else {
      _days = <_EditableDay>[
        _EditableDay(name: 'Día 1', exercises: <RoutineExercise>[]),
      ];
    }

    _dayNameController = TextEditingController(text: _days.first.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _dayNameController.dispose();
    super.dispose();
  }

  _EditableDay get _currentDay => _days[_selectedDayIndex];

  void _selectDay(int index) {
    setState(() {
      _selectedDayIndex = index;
      _dayNameController.text = _days[index].name;
    });
  }

  void _addDay() {
    setState(() {
      final nextNumber = _days.length + 1;
      _days.add(
        _EditableDay(name: 'Día $nextNumber', exercises: <RoutineExercise>[]),
      );
      _selectedDayIndex = _days.length - 1;
      _dayNameController.text = _currentDay.name;
    });
  }

  void _removeCurrentDay() {
    if (_days.length <= 1) {
      return;
    }
    setState(() {
      _days.removeAt(_selectedDayIndex);
      _selectedDayIndex = _selectedDayIndex.clamp(0, _days.length - 1);
      _dayNameController.text = _currentDay.name;
    });
  }

  Future<void> _addExerciseFromCatalog() async {
    final excluded = _currentDay.exercises.map((e) => e.exerciseId).toSet();
    final picked = await ExercisePickerSheet.show(
      context,
      repository: _exerciseRepository,
      excludedExerciseIds: excluded,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _currentDay.exercises.add(
        RoutineExercise(
          dayIndex: _selectedDayIndex + 1,
          dayName: _currentDay.name,
          exerciseId: picked.id,
          orderIndex: _currentDay.exercises.length,
          targetSets: 3,
          targetReps: _defaultRepsForGoal(_goal),
          restSeconds: _defaultRestForGoal(_goal),
          exercise: picked,
        ),
      );
    });
  }

  String _defaultRepsForGoal(RoutineGoal goal) {
    return switch (goal) {
      RoutineGoal.strength => '5',
      RoutineGoal.hypertrophy => '8-12',
      RoutineGoal.recomposition => '10-12',
      RoutineGoal.endurance => '15-20',
    };
  }

  int _defaultRestForGoal(RoutineGoal goal) {
    return switch (goal) {
      RoutineGoal.strength => 150,
      RoutineGoal.hypertrophy => 90,
      RoutineGoal.recomposition => 75,
      RoutineGoal.endurance => 45,
    };
  }

  Future<void> _editExercisePrescription(int index) async {
    final current = _currentDay.exercises[index];
    var sets = current.targetSets;
    final repsController = TextEditingController(text: current.targetReps);
    var restSeconds = current.restSeconds;

    final updated = await showModalBottomSheet<RoutineExercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    current.displayName,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Text('Series', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      IconButton(
                        onPressed: sets > 1
                            ? () => setModalState(() => sets--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$sets',
                        style: theme.textTheme.titleMedium,
                      ),
                      IconButton(
                        onPressed: sets < 10
                            ? () => setModalState(() => sets++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: repsController,
                    decoration: const InputDecoration(
                      labelText: 'Repeticiones objetivo (ej. 8-12 o 10)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: const <String>['5', '6-8', '8-12', '12-15']
                        .map(
                          (preset) => ActionChip(
                            label: Text(preset),
                            onPressed: () {
                              repsController.text = preset;
                            },
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 14),
                  Text('Descanso (segundos)', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const <int>[45, 60, 75, 90, 120, 150]
                        .map(
                          (sec) => ChoiceChip(
                            label: Text('${sec}s'),
                            selected: restSeconds == sec,
                            onSelected: (_) =>
                                setModalState(() => restSeconds = sec),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final reps = repsController.text.trim().isEmpty
                            ? current.targetReps
                            : repsController.text.trim();
                        Navigator.of(sheetContext).pop(
                          current.copyWith(
                            targetSets: sets,
                            targetReps: reps,
                            restSeconds: restSeconds,
                          ),
                        );
                      },
                      child: const Text('Aplicar cambios'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    repsController.dispose();

    if (updated != null && mounted) {
      setState(() {
        _currentDay.exercises[index] = updated;
      });
    }
  }

  void _reorderExercises(int oldIndex, int newIndex) {
    setState(() {
      final moved = _currentDay.exercises.removeAt(oldIndex);
      _currentDay.exercises.insert(newIndex, moved);
    });
  }

  Future<void> _saveRoutine() async {
    if (_isSaving) {
      return;
    }
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showValidationMessage('Escribe un nombre para tu rutina.');
      return;
    }

    final nonEmptyDays = _days
        .where((day) => day.exercises.isNotEmpty)
        .toList(growable: false);
    if (nonEmptyDays.isEmpty) {
      _showValidationMessage(
        'Agrega al menos un ejercicio desde el catálogo antes de guardar.',
      );
      return;
    }

    setState(() => _isSaving = true);

    final builtDays = <RoutineDay>[];
    for (var d = 0; d < nonEmptyDays.length; d++) {
      final editable = nonEmptyDays[d];
      final dayName = editable.name.trim().isEmpty
          ? 'Día ${d + 1}'
          : editable.name.trim();
      final items = <RoutineExercise>[
        for (var i = 0; i < editable.exercises.length; i++)
          editable.exercises[i].copyWith(
            dayIndex: d + 1,
            dayName: dayName,
            orderIndex: i,
          ),
      ];
      builtDays.add(
        RoutineDay(
          dayIndex: d + 1,
          dayName: dayName,
          exercises: items,
        ),
      );
    }

    final routine = Routine(
      id: widget.initialRoutine?.id,
      name: name,
      description: _descriptionController.text.trim().isEmpty
          ? 'Rutina personalizada de ${builtDays.length} días.'
          : _descriptionController.text.trim(),
      goal: _goal,
      daysPerWeek: builtDays.length,
      estimatedMinutes: _estimatedMinutes,
      isGenerated: widget.initialRoutine?.isGenerated ?? false,
      createdAt: widget.initialRoutine?.createdAt ?? DateTime.now(),
      days: builtDays,
    );

    await _routineRepository.saveRoutine(routine);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _showValidationMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar rutina' : 'Crear rutina manual'),
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de la rutina',
                          hintText: 'Ej. Torso / Pierna personal',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Descripción (opcional)',
                          hintText: 'Notas o enfoque de la rutina',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Objetivo', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: RoutineGoal.values
                            .map(
                              (goal) => ChoiceChip(
                                label: Text(goal.label),
                                selected: _goal == goal,
                                onSelected: (_) => setState(() => _goal = goal),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Duración estimada',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: RoutineGeneratorService.supportedMinutes
                            .map(
                              (minutes) => ChoiceChip(
                                label: Text('$minutes min'),
                                selected: _estimatedMinutes == minutes,
                                onSelected: (_) =>
                                    setState(() => _estimatedMinutes = minutes),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionHeader(
                  title: 'Días (${_days.length})',
                  trailing: TextButton.icon(
                    onPressed: _addDay,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Añadir día'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      return ChoiceChip(
                        label: Text(_days[index].name),
                        selected: index == _selectedDayIndex,
                        onSelected: (_) => _selectDay(index),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _dayNameController,
                        onChanged: (value) {
                          setState(() {
                            _currentDay.name = value;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Nombre del día (ej. Torso A, Pierna B)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_days.length > 1) ...<Widget>[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Eliminar este día',
                        onPressed: _removeCurrentDay,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                SectionHeader(
                  title: 'Ejercicios del día',
                  trailing: Text(
                    'Arrastra para reordenar',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_currentDay.exercises.isEmpty)
                  SectionCard(
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons.playlist_add_rounded,
                          size: 32,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sin ejercicios en este día todavía',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Agrega ejercicios desde el catálogo para configurar series, reps y descansos.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _currentDay.exercises.length,
                    onReorderItem: _reorderExercises,
                    itemBuilder: (context, index) {
                      final item = _currentDay.exercises[index];
                      return Padding(
                        key: ValueKey<String>(
                          '${_selectedDayIndex}_${item.exerciseId}_$index',
                        ),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RoutineExerciseTile(
                          item: item,
                          index: index,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Ajustar series y reps',
                                onPressed: () =>
                                    _editExercisePrescription(index),
                                icon: const Icon(Icons.tune_rounded, size: 19),
                              ),
                              IconButton(
                                tooltip: 'Quitar ejercicio',
                                onPressed: () {
                                  setState(() {
                                    _currentDay.exercises.removeAt(index);
                                  });
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 19,
                                ),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(Icons.drag_handle_rounded),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _addExerciseFromCatalog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Agregar ejercicio del catálogo'),
                ),
              ],
            ),
          ),
          Container(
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
                  onPressed: _isSaving ? null : _saveRoutine,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _isEditing ? 'Guardar cambios' : 'Guardar rutina',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableDay {
  _EditableDay({
    required this.name,
    required this.exercises,
  });

  String name;
  final List<RoutineExercise> exercises;
}
