import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/progress_analytics.dart';
import 'weekly_volume_chart.dart';

/// Distribución visual de series y volumen por grupo muscular en el periodo activo.
class MuscleDistributionCard extends StatelessWidget {
  const MuscleDistributionCard({
    super.key,
    required this.breakdown,
    required this.rangeLabel,
    this.weightUnit = WeightUnit.kg,
  });

  final List<MuscleVolumeBreakdown> breakdown;
  final String rangeLabel;
  final WeightUnit weightUnit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.pie_chart_outline_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.progressMuscleTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusPill(label: rangeLabel, color: colorScheme.secondary),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.progressMuscleSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          if (breakdown.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.progressMuscleEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            Column(
              children: <Widget>[
                for (var i = 0; i < breakdown.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _MuscleBarRow(
                    item: breakdown[i],
                    isTop: i == 0,
                    weightUnit: weightUnit,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _MuscleBarRow extends StatelessWidget {
  const _MuscleBarRow({
    required this.item,
    required this.isTop,
    required this.weightUnit,
  });

  final MuscleVolumeBreakdown item;
  final bool isTop;
  final WeightUnit weightUnit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final barColor = isTop ? colorScheme.primary : colorScheme.secondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                item.muscle.localizedLabel(l10n),
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(
              l10n
                  .progressMuscleRowMeta(
                    item.setsCount,
                    WeeklyVolumeChartCard.formatCompactVolume(
                      item.volumeKg,
                      unit: weightUnit,
                    ),
                  )
                  .replaceAll(' kg', ' ${weightUnit.label}'),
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
            value: item.share.clamp(0.05, 1.0),
            minHeight: 8,
            color: barColor,
            backgroundColor: colorScheme.surfaceContainerHigh,
          ),
        ),
      ],
    );
  }
}
