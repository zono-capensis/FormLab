import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/exercise_seed.dart';
import '../domain/exercise.dart';

/// Pestaña **Entreno**: acceso al Catálogo de Ejercicios y módulos de entreno.
class WorkoutPage extends StatefulWidget {
  const WorkoutPage({
    super.key,
    this.repository,
  });

  final ExerciseRepository? repository;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final ExerciseRepository _repository;
  int _exerciseCount = initialExerciseSeed.length;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ExerciseRepository();
    _loadCount();
  }

  Future<void> _loadCount() async {
    final count = await _repository.countExercises();
    if (!mounted) {
      return;
    }
    setState(() {
      _exerciseCount = count;
    });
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
          'Catálogo técnico, rutinas y cardio',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        _ExerciseCatalogAccessCard(
          exerciseCount: _exerciseCount,
          onOpenAll: () => _openCatalog(),
          onSelectMuscle: (muscle) => _openCatalog(muscle: muscle),
        ),
        const SizedBox(height: 14),
        ModulePlaceholderCard(
          icon: Icons.fitness_center_rounded,
          title: 'Mis rutinas y generador',
          description:
              'Constructor manual de rutinas y generador offline adaptable a '
              'tu equipo, nivel de fatiga y disponibilidad semanal.',
          accentColor: colorScheme.primary,
          phaseTag: 'Fase 3',
          highlights: const <String>[
            'Constructor manual',
            'Generador offline',
            'Volumen balanceado',
          ],
        ),
        const SizedBox(height: 14),
        ModulePlaceholderCard(
          icon: Icons.play_circle_outline_rounded,
          title: 'Sesión activa',
          description:
              'Registro rápido de series y repeticiones con historial fantasma, '
              'temporizador de descanso en segundo plano y reemplazo dinámico en vivo.',
          accentColor: colorScheme.secondary,
          phaseTag: 'Fases 4 – 5',
          highlights: const <String>[
            'Historial fantasma',
            'Rest timer',
            'Reemplazo en vivo',
          ],
        ),
        const SizedBox(height: 14),
        ModulePlaceholderCard(
          icon: Icons.directions_run_rounded,
          title: 'Cardio y caminadora',
          description:
              'Seguimiento de sesiones de caminadora, inclinación, ritmo y cálculo '
              'estimado de gasto calórico listo para exportar a Macrolab.',
          accentColor: colors.cardioAccent,
          phaseTag: 'Fase 4',
          highlights: const <String>[
            'Caminadora',
            'Zonas de esfuerzo',
            'Gasto calórico',
          ],
        ),
      ],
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
            child: FilledButton.icon(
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
