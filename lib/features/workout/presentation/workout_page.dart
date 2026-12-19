import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';

/// Pestaña **Entreno**: estructura inicial para rutinas, sesión activa y cardio.
class WorkoutPage extends StatelessWidget {
  const WorkoutPage({super.key});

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
          'Rutinas, sesión activa y cardio',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        ModulePlaceholderCard(
          icon: Icons.fitness_center_rounded,
          title: 'Mis rutinas y generador',
          description:
              'Constructor manual de rutinas, catálogo de ejercicios con guías '
              'visuales de técnica y generador offline adaptable a tu equipo.',
          accentColor: colorScheme.primary,
          phaseTag: 'Fases 2 – 3',
          highlights: const <String>[
            'Catálogo técnico',
            'Constructor manual',
            'Generador offline',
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
