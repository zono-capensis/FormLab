import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/progress_analytics.dart';
import 'weekly_volume_chart.dart';

enum _CorrelationView {
  byReadiness,
  bySleep,
}

/// Tarjeta comparativa de Sueño / Readiness diario frente al volumen levantado.
class SleepPerformanceCard extends StatefulWidget {
  const SleepPerformanceCard({
    super.key,
    required this.correlation,
    this.weightUnit = WeightUnit.kg,
  });

  final SleepPerformanceCorrelation correlation;
  final WeightUnit weightUnit;

  @override
  State<SleepPerformanceCard> createState() => _SleepPerformanceCardState();
}

class _SleepPerformanceCardState extends State<SleepPerformanceCard> {
  _CorrelationView _view = _CorrelationView.byReadiness;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                  l10n.progressSleepTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (corr.averageSleepHours != null)
                StatusPill(
                  label: l10n.progressSleepAvgBadge(
                    corr.averageSleepHours!.toStringAsFixed(1),
                  ),
                  color: colors.readinessGreen,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.progressSleepSubtitle,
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
                    label: Text(
                      view == _CorrelationView.byReadiness
                          ? l10n.progressSleepByReadiness
                          : l10n.progressSleepByHours,
                    ),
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
                l10n.progressSleepEmpty,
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
    final l10n = context.l10n;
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
            label: buckets[i].level.localizedLabel(l10n),
            sessionsCount: buckets[i].sessionsCount,
            averageVolumeKg: buckets[i].averageVolumeKg,
            weightUnit: widget.weightUnit,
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
    final l10n = context.l10n;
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
            label: l10n.progressSleepRangeLabel(buckets[i].label),
            sessionsCount: buckets[i].sessionsCount,
            averageVolumeKg: buckets[i].averageVolumeKg,
            weightUnit: widget.weightUnit,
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
    required this.weightUnit,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int sessionsCount;
  final double averageVolumeKg;
  final WeightUnit weightUnit;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                  ? l10n
                        .progressSleepPerSession(
                          WeeklyVolumeChartCard.formatCompactVolume(
                            averageVolumeKg,
                            unit: weightUnit,
                          ),
                          sessionsCount,
                        )
                        .replaceAll(' kg/', ' ${weightUnit.label}/')
                  : l10n.progressSleepNoSessions,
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
