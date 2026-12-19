import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';

/// Pestaña **Progreso**: estructura inicial para gráficas de volumen y sueño.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Text(
          'ANALÍTICAS',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Volumen, sobrecarga y sueño',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        const Row(
          children: <Widget>[
            Expanded(
              child: _EmptyKpiCard(
                label: 'Volumen semanal',
                value: '0 kg',
                icon: Icons.bar_chart_rounded,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _EmptyKpiCard(
                label: 'Sueño medio',
                value: '-- h',
                icon: Icons.bedtime_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _ChartPlaceholderCard(
          title: 'Volumen semanal y sobrecarga progresiva',
          subtitle: 'Evolución de tonelaje y series efectivas por grupo muscular.',
          accentColor: colorScheme.primary,
          phaseTag: 'Fase 7',
        ),
        const SizedBox(height: 14),
        _ChartPlaceholderCard(
          title: 'Sueño vs. Readiness y rendimiento',
          subtitle:
              'Correlación entre horas de descanso, check-in matutino y carga levantada.',
          accentColor: colors.readinessGreen,
          phaseTag: 'Fase 7',
        ),
      ],
    );
  }
}

class _EmptyKpiCard extends StatelessWidget {
  const _EmptyKpiCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPlaceholderCard extends StatelessWidget {
  const _ChartPlaceholderCard({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.phaseTag,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final String phaseTag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              const SizedBox(width: 8),
              StatusPill(label: phaseTag, color: accentColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 112,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: const <double>[0.28, 0.45, 0.36, 0.62, 0.52, 0.74, 0.40]
                        .map(
                          (factor) => FractionallySizedBox(
                            heightFactor: factor,
                            child: Container(
                              width: 18,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sin datos registrados todavía',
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
