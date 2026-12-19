import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/cardio_repository.dart';
import '../data/exercise_repository.dart';
import '../data/exercise_seed.dart';
import '../data/routine_repository.dart';
import '../data/workout_session_repository.dart';
import '../domain/cardio_session.dart';
import '../domain/exercise.dart';
import '../domain/routine.dart';
import '../domain/workout_session.dart';
import 'active_workout_screen.dart';
import 'cardio_page.dart';
import 'routine_builder_page.dart';
import 'routine_detail_page.dart';
import 'routine_generator_page.dart';

/// Pestaña **Entreno**: Sesión libre, Cardio, Mis Rutinas, Generador y Catálogo.
class WorkoutPage extends StatefulWidget {
  const WorkoutPage({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.sessionRepository,
    this.cardioRepository,
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final WorkoutSessionRepository? sessionRepository;
  final CardioRepository? cardioRepository;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final WorkoutSessionRepository _sessionRepository;
  late final CardioRepository _cardioRepository;

  int _exerciseCount = initialExerciseSeed.length;
  List<Routine> _routines = const <Routine>[];
  List<WorkoutSession> _recentWorkouts = const <WorkoutSession>[];
  List<CardioSession> _recentCardio = const <CardioSession>[];
  bool _loadingRoutines = true;

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _sessionRepository = widget.sessionRepository ?? WorkoutSessionRepository();
    _cardioRepository = widget.cardioRepository ?? CardioRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait<Object>(<Future<Object>>[
      _exerciseRepository.countExercises(),
      _routineRepository.getRoutines(),
      _sessionRepository.getRecentSessions(limit: 5),
      _cardioRepository.getRecentCardioSessions(limit: 5),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _exerciseCount = results[0] as int;
      _routines = results[1] as List<Routine>;
      _recentWorkouts = results[2] as List<WorkoutSession>;
      _recentCardio = results[3] as List<CardioSession>;
      _loadingRoutines = false;
    });
  }

  Future<void> _openFreeWorkout() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ActiveWorkoutScreen(
          sessionRepository: _sessionRepository,
          exerciseRepository: _exerciseRepository,
        ),
      ),
    );
    if (saved == true) {
      await _loadData();
    }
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
    final controller = TextEditingController(text: routine.name);
    final updatedName = await showDialog<String>(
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar rutina'),
          content: Text(
            '¿Seguro que quieres eliminar "${routine.name}"?',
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
    if (confirmed == true) {
      await _routineRepository.deleteRoutine(id);
      await _loadData();
    }
  }

  void _openCatalog({MuscleGroup? muscle}) {
    Navigator.of(context).pushNamed(
      AppRoutes.exerciseCatalog,
      arguments: muscle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Text(
          'ENTRENAMIENTO',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Sesiones, rutinas y cardio',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.play_circle_outline_rounded,
                title: 'Entreno libre',
                subtitle: 'Sesión en vivo',
                accentColor: colors.readinessGreen,
                onTap: _openFreeWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.directions_run_rounded,
                title: 'Registrar Cardio',
                subtitle: _recentCardio.isEmpty
                    ? 'Caminadora / MET'
                    : '${_recentCardio.length} recientes',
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
                title: 'Generar rutina',
                subtitle: 'Asistente offline',
                accentColor: colorScheme.primary,
                onTap: _openGenerator,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickRoutineActionCard(
                icon: Icons.edit_note_rounded,
                title: 'Crear manual',
                subtitle: 'A tu medida',
                accentColor: colorScheme.secondary,
                onTap: () => _openManualBuilder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'Mis Rutinas',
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
                  onEdit: () => _openManualBuilder(initialRoutine: _routines[i]),
                  onDelete: () => _deleteRoutine(_routines[i]),
                ),
              ],
            ],
          ),
        if (_recentWorkouts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Últimas sesiones',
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
        const SectionHeader(title: 'Técnica y catálogo'),
        const SizedBox(height: 10),
        _ExerciseCatalogAccessCard(
          exerciseCount: _exerciseCount,
          onOpenAll: () => _openCatalog(),
          onSelectMuscle: (muscle) => _openCatalog(muscle: muscle),
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Próximo módulo IA'),
        const SizedBox(height: 10),
        ModulePlaceholderCard(
          icon: Icons.swap_horiz_rounded,
          title: 'Adaptación inteligente y reemplazo en vivo',
          description:
              'Sugerencias automáticas por fatiga, equipo ocupado o molestias '
              'articulares potenciadas con Gemini durante tu sesión activa.',
          accentColor: colorScheme.secondary,
          phaseTag: 'Fase 5',
          highlights: const <String>[
            'Reemplazo en vivo',
            'Cuidado articular',
            'Gemini IA',
          ],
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final minutes = (session.durationSeconds / 60).ceil();
    final volumeLabel = session.totalVolume == session.totalVolume.roundToDouble()
        ? '${session.totalVolume.toInt()} kg'
        : '${session.totalVolume.toStringAsFixed(1)} kg';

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
                  '${session.completedSetsCount} series · $volumeLabel · $minutes min · ${session.estimatedCalories} kcal',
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
                'Aún no tienes rutinas guardadas',
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Genera un plan balanceado offline en segundos según tus días y equipo, '
            'o construye tu propia rutina paso a paso.',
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
                  label: const Text('Generar plan'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: onCreateManual,
                child: const Text('Manual'),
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
                          label: routine.goal.label,
                          color: colorScheme.primary,
                        ),
                        StatusPill(
                          label: '${routine.daysPerWeek} días',
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: '~${routine.estimatedMinutes} min',
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: routine.isGenerated ? 'Generada' : 'Manual',
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${routine.totalExercises} ejercicios · ${routine.totalSets} series semanales',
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
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Editar'),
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
                      'Catálogo de ejercicios',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    StatusPill(
                      label: '$exerciseCount ejercicios · Offline',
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
            'Explora técnicas posturales, claves de ejecución, errores comunes '
            'y etiquetas de fatiga o cuidado articular por músculo y equipo.',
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
                    label: Text(muscle.label),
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
              label: const Text('Explorar catálogo completo'),
            ),
          ),
        ],
      ),
    );
  }
}
