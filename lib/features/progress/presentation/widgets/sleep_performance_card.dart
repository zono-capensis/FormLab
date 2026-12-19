import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/progress_analytics.dart';
import 'weekly_volume_chart.dart';

enum _CorrelationView {
  byReadiness('Por Readiness'),
  bySleep('Por horas de sueño');

  const _CorrelationView(this.label);

  final String label;
}

/// Tarjeta comparativa de Sueño / Readiness diario frente al volumen levantado.
class SleepPerformanceCard extends StatefulWidget {
  const SleepPerformanceCard({
    super.key,
    required this.correlation,
  });

  final SleepPerformanceCorrelation correlation;

  @override
  State<SleepPerformanceCard> createState() => _SleepPerformanceCardState();
}

class _SleepPerformanceCardState extends State<SleepPerformanceCard> {
  _CorrelationView _view = _CorrelationView.byReadiness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final corr = widget.correlation;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.bedtime_outlined,
                size: 20,
                color: colors.readinessGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sueño y Readiness vs. Rendimiento',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (corr.averageSleepHours != null)
                StatusPill(
                  label: '${corr.averageSleepHours!.toStringAsFixed(1)} h prom.',
                  color: colors.readinessGreen,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Volumen promedio levantado en los días que coinciden con tu check-in matutino.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: _CorrelationView.values
                .map(
                  (view) => ChoiceChip(
                    label: Text(view.label),
                    selected: _view == view,
                    onSelected: (_) => setState(() => _view = view),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 14),
          if (corr.matchedSessionsCount == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Registra tu check-in matutino en la pestaña Hoy los días que entrenes '
                'para descubrir cómo impacta tu descanso en el volumen levantado.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else if (_view == _CorrelationView.byReadiness)
            _buildReadinessBars(context, corr.byReadiness, colors)
          else
            _buildSleepBars(context, corr.bySleepRange, colorScheme, colors),
        ],
      ),
    );
  }

  Widget _buildReadinessBars(
    BuildContext context,
    List<ReadinessVolumeBucket> buckets,
    FormLabColors colors,
  ) {
    final maxAvg = buckets.fold<double>(
      0,
      (m, b) => b.averageVolumeKg > m ? b.averageVolumeKg : m,
    );
    final safeMax = maxAvg > 0 ? maxAvg : 1.0;

    return Column(
      children: <Widget>[
        for (var i = 0; i < buckets.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          _CorrelationBarRow(
            label: buckets[i].level.label,
            sessionsCount: buckets[i].sessionsCount,
            averageVolumeKg: buckets[i].averageVolumeKg,
            ratio: buckets[i].sessionsCount > 0
                ? (buckets[i].averageVolumeKg / safeMax).clamp(0.08, 1.0)
                : 0.0,
            color: switch (buckets[i].level) {
              ReadinessLevel.optimal => colors.readinessGreen,
              ReadinessLevel.moderate => colors.readinessYellow,
              ReadinessLevel.low => colors.readinessRed,
              ReadinessLevel.pending => colors.readinessNeutral,
            },
          ),
        ],
      ],
    );
  }

  Widget _buildSleepBars(
    BuildContext context,
    List<SleepVolumeBucket> buckets,
    ColorScheme colorScheme,
    FormLabColors colors,
  ) {
    final maxAvg = buckets.fold<double>(
      0,
      (m, b) => b.averageVolumeKg > m ? b.averageVolumeKg : m,
    );
    final safeMax = maxAvg > 0 ? maxAvg : 1.0;

    final palette = <Color>[
      colors.readinessRed,
      colors.readinessYellow,
      colors.readinessGreen,
    ];

    return Column(
      children: <Widget>[
        for (var i = 0; i < buckets.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          _CorrelationBarRow(
            label: 'Sueño ${buckets[i].label}',
            sessionsCount: buckets[i].sessionsCount,
            averageVolumeKg: buckets[i].averageVolumeKg,
            ratio: buckets[i].sessionsCount > 0
                ? (buckets[i].averageVolumeKg / safeMax).clamp(0.08, 1.0)
                : 0.0,
            color: palette[i % palette.length],
          ),
        ],
      ],
    );
  }
}

class _CorrelationBarRow extends StatelessWidget {
  const _CorrelationBarRow({
    required this.label,
    required this.sessionsCount,
    required this.averageVolumeKg,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int sessionsCount;
  final double averageVolumeKg;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: theme.textTheme.labelLarge),
            ),
            Text(
              sessionsCount > 0
                  ? '${WeeklyVolumeChartCard.formatCompactVolume(averageVolumeKg)} kg/ses. ($sessionsCount)'
                  : 'Sin sesiones',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            color: color,
            backgroundColor: colorScheme.surfaceContainerHigh,
          ),
        ),
      ],
    );
  }
}
