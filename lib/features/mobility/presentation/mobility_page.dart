import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';

/// Pestaña **Movilidad**: estructura inicial para micro-rutinas posturales.
class MobilityPage extends StatelessWidget {
  const MobilityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Text(
          'MOVILIDAD POSTURAL',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.mobilityAccent,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Micro-rutinas para jornadas en PC',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        ModulePlaceholderCard(
          icon: Icons.self_improvement_rounded,
          title: 'Pausas activas guiadas',
          description:
              'Secuencias cortas de 3 a 8 minutos diseñadas para descargar '
              'tensión acumulada frente al escritorio y mejorar tu postura.',
          accentColor: colors.mobilityAccent,
          phaseTag: 'Fase 6',
          highlights: const <String>[
            '3 – 8 min',
            'Sin equipo',
            'Cues posturales',
          ],
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Protocolos planificados'),
        const SizedBox(height: 10),
        const _PlannedRoutineRow(
          icon: Icons.airline_seat_recline_normal_rounded,
          title: 'Cuello y cintura escapular',
          duration: '4 min',
          focus: 'Tensión cervical y hombros adelantados',
        ),
        const SizedBox(height: 10),
        const _PlannedRoutineRow(
          icon: Icons.accessibility_new_rounded,
          title: 'Descompresión lumbar y cadera',
          duration: '6 min',
          focus: 'Flexores de cadera y movilidad torácica',
        ),
        const SizedBox(height: 10),
        const _PlannedRoutineRow(
          icon: Icons.pan_tool_alt_outlined,
          title: 'Muñecas y antebrazos',
          duration: '3 min',
          focus: 'Descarga de teclado y preparación para empuje',
        ),
      ],
    );
  }
}

class _PlannedRoutineRow extends StatelessWidget {
  const _PlannedRoutineRow({
    required this.icon,
    required this.title,
    required this.duration,
    required this.focus,
  });

  final IconData icon;
  final String title;
  final String duration;
  final String focus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.mobilityAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: colors.mobilityAccent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  focus,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              duration,
              style: theme.textTheme.labelSmall?.copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
