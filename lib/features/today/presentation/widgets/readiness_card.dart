import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/readiness_calculator_service.dart';

/// Tarjeta del semáforo de recuperación/readiness diario (0–100 + recomendación).
class ReadinessCard extends StatelessWidget {
  const ReadinessCard({
    super.key,
    this.level = ReadinessLevel.pending,
    this.score,
    this.recommendation,
  });

  final ReadinessLevel level;
  final int? score;
  final String? recommendation;

  factory ReadinessCard.fromCheckin(
    DailyCheckin? checkin, {
    Key? key,
    ReadinessCalculatorService calculator = const ReadinessCalculatorService(),
  }) {
    if (checkin == null || checkin.readinessStatus == ReadinessLevel.pending) {
      return ReadinessCard(key: key);
    }
    final resolvedScore = checkin.readinessScore;
    final assessment = resolvedScore != null
        ? calculator.classifyScore(resolvedScore)
        : null;
    return ReadinessCard(
      key: key,
      level: assessment?.level ?? checkin.readinessStatus,
      score: resolvedScore,
      recommendation: assessment?.recommendation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FormLabColors>()!;

    final statusColor = switch (level) {
      ReadinessLevel.optimal => colors.readinessGreen,
      ReadinessLevel.moderate => colors.readinessYellow,
      ReadinessLevel.low => colors.readinessRed,
      ReadinessLevel.pending => colors.readinessNeutral,
    };

    final pillLabel = score != null ? '$score/100 · ${level.label}' : level.label;

    return SectionCard(
      borderColor: level != ReadinessLevel.pending
          ? statusColor.withValues(alpha: 0.5)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.monitor_heart_outlined,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Semáforo de Readiness',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: pillLabel,
                color: statusColor,
                icon: Icons.circle,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _ReadinessLightItem(
                  label: 'Óptimo',
                  subtitle: '75–100 · Apretar',
                  color: colors.readinessGreen,
                  active: level == ReadinessLevel.optimal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ReadinessLightItem(
                  label: 'Moderado',
                  subtitle: '50–74 · Mantener',
                  color: colors.readinessYellow,
                  active: level == ReadinessLevel.moderate,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ReadinessLightItem(
                  label: 'Descarga',
                  subtitle: '<50 · Recuperar',
                  color: colors.readinessRed,
                  active: level == ReadinessLevel.low,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            recommendation ??
                'Completa tu check-in matutino para calcular tu nivel de recuperación '
                    'y adaptar el volumen e intensidad del entrenamiento.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadinessLightItem extends StatelessWidget {
  const _ReadinessLightItem({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.active,
  });

  final String label;
  final String subtitle;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = active ? color : color.withValues(alpha: 0.25);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.14)
            : theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? color.withValues(alpha: 0.55) : Colors.transparent,
        ),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: effectiveColor,
              boxShadow: active
                  ? <BoxShadow>[
                      BoxShadow(
                        color: color.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: active
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
