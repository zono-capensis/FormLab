import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../domain/exercise.dart';
import '../domain/routine.dart';
import '../domain/routine_generator_service.dart';
import 'widgets/routine_exercise_tile.dart';

/// Asistente paso a paso para generar rutinas balanceadas 100% offline.
class RoutineGeneratorPage extends StatefulWidget {
  const RoutineGeneratorPage({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.generatorService = const RoutineGeneratorService(),
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final RoutineGeneratorService generatorService;

  @override
  State<RoutineGeneratorPage> createState() => _RoutineGeneratorPageState();
}

class _RoutineGeneratorPageState extends State<RoutineGeneratorPage> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;

  int _daysPerWeek = 4;
  int _estimatedMinutes = 60;
  RoutineGoal _goal = RoutineGoal.recomposition;
  final Set<GeneratorEquipmentOption> _equipment = <GeneratorEquipmentOption>{
    GeneratorEquipmentOption.fullGym,
  };
  int _variationSeed = 0;

  List<Exercise> _catalog = const <Exercise>[];
  Routine? _previewRoutine;
  int _previewDayIndex = 0;
  final TextEditingController _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _loadCatalog();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    final exercises = await _exerciseRepository.getExercises();
    if (!mounted) {
      return;
    }
    setState(() {
      _catalog = exercises;
    });
  }

  String _splitHint(int days) {
    return switch (days) {
      2 || 3 => 'Split automático: Full Body',
      4 => 'Split automático: Torso / Pierna',
      _ => 'Split automático: Push / Pull / Legs + Torso / Pierna',
    };
  }

  void _toggleEquipment(GeneratorEquipmentOption option, bool selected) {
    setState(() {
      if (option == GeneratorEquipmentOption.fullGym) {
        if (selected) {
          _equipment
            ..clear()
            ..add(GeneratorEquipmentOption.fullGym);
        } else if (_equipment.length > 1) {
          _equipment.remove(option);
        }
      } else {
        _equipment.remove(GeneratorEquipmentOption.fullGym);
        if (selected) {
          _equipment.add(option);
        } else {
          _equipment.remove(option);
        }
        if (_equipment.isEmpty) {
          _equipment.add(GeneratorEquipmentOption.bodyweight);
        }
      }
    });
  }

  Future<void> _generatePreview({bool nextVariant = false}) async {
    if (_catalog.isEmpty) {
      await _loadCatalog();
    }
    if (!mounted || _catalog.isEmpty) {
      return;
    }
    final seed = nextVariant ? _variationSeed + 1 : 0;
    final generated = widget.generatorService.generate(
      catalog: _catalog,
      config: RoutineGeneratorConfig(
        daysPerWeek: _daysPerWeek,
        estimatedMinutes: _estimatedMinutes,
        goal: _goal,
        equipmentOptions: Set<GeneratorEquipmentOption>.from(_equipment),
        variationSeed: seed,
      ),
    );
    setState(() {
      _variationSeed = seed;
      _previewRoutine = generated;
      _previewDayIndex = 0;
      _nameController.text = generated.name;
    });
  }

  Future<void> _savePreview() async {
    final preview = _previewRoutine;
    if (preview == null || _isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    final finalName = _nameController.text.trim().isEmpty
        ? preview.name
        : _nameController.text.trim();

    await _routineRepository.saveRoutine(
      preview.copyWith(name: finalName),
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPreviewStep = _previewRoutine != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPreviewStep ? 'Vista previa de rutina' : 'Generar rutina offline',
        ),
        leading: isPreviewStep
            ? IconButton(
                tooltip: 'Volver a configuración',
                onPressed: () => setState(() => _previewRoutine = null),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
      ),
      body: isPreviewStep ? _buildPreviewStep(context) : _buildConfigStep(context),
    );
  }

  Widget _buildConfigStep(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        StatusPill(
          label: 'Paso 1 de 2 · Motor 100% offline',
          color: colorScheme.primary,
          icon: Icons.auto_awesome_outlined,
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '¿Cuántos días por semana entrenas?',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _splitHint(_daysPerWeek),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RoutineGeneratorService.supportedDays
                    .map(
                      (days) => ChoiceChip(
                        label: Text('$days días'),
                        selected: _daysPerWeek == days,
                        onSelected: (_) => setState(() => _daysPerWeek = days),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Tiempo disponible por sesión',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Ajusta automáticamente el número de ejercicios y series.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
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
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Objetivo principal',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Define los rangos de repeticiones y tiempos de descanso.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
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
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Equipamiento disponible',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Selecciona uno o varios equipos según tu lugar de entrenamiento.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GeneratorEquipmentOption.values
                    .map(
                      (option) => FilterChip(
                        label: Text(option.label),
                        selected: _equipment.contains(option),
                        onSelected: (selected) =>
                            _toggleEquipment(option, selected),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _generatePreview,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Generar vista previa'),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewStep(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final routine = _previewRoutine!;
    final currentDay = routine.days[_previewDayIndex];

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: <Widget>[
              StatusPill(
                label: 'Paso 2 de 2 · Revisa y guarda tu plan',
                color: colorScheme.primary,
                icon: Icons.check_circle_outline_rounded,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Nombre de la rutina',
                  filled: true,
                  fillColor: colorScheme.surfaceContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        StatusPill(
                          label: '${routine.daysPerWeek} días',
                          color: colorScheme.primary,
                        ),
                        StatusPill(
                          label: '~${routine.estimatedMinutes} min',
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: routine.goal.label,
                          color: colorScheme.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      routine.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: routine.days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final day = routine.days[index];
                    return ChoiceChip(
                      label: Text('Día ${day.dayIndex}: ${day.dayName}'),
                      selected: index == _previewDayIndex,
                      onSelected: (_) =>
                          setState(() => _previewDayIndex = index),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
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
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _generatePreview(nextVariant: true),
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: const Text('Variante'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _savePreview,
                    icon: const Icon(Icons.bookmark_added_outlined, size: 18),
                    label: const Text('Guardar rutina'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
