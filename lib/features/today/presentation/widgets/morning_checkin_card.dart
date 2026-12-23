import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/ecosystem/health_connect_readiness_service.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';

/// Tarjeta del Check-in matutino (estado pendiente o métricas del día registradas).
class MorningCheckinCard extends StatelessWidget {
  const MorningCheckinCard({
    super.key,
    required this.onStartCheckin,
    this.checkin,
    this.healthBiometrics,
  });

  final VoidCallback onStartCheckin;
  final DailyCheckin? checkin;
  final HealthConnectBiometrics? healthBiometrics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final isCompleted =
        checkin != null && checkin!.readinessStatus != ReadinessLevel.pending;

    final effectiveSleepHours =
        checkin?.sleepHours ?? healthBiometrics?.sleepHours;
    final sleepText = effectiveSleepHours != null
        ? '${effectiveSleepHours.toStringAsFixed(1)} h'
        : '-- h';
    final energyText = checkin?.energyLevel != null
        ? '${checkin!.energyLevel} / 5'
        : '-- / 5';
    final stressText = checkin?.stressLevel != null
        ? '${checkin!.stressLevel} / 5'
        : '-- / 5';

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.wb_twilight_rounded,
                color: colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.checkinTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: isCompleted
                    ? l10n.checkinStatusCompleted
                    : l10n.checkinStatusPending,
                color:
                    isCompleted ? colors.readinessGreen : colorScheme.secondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isCompleted
                ? l10n.checkinCompletedDesc(
                    '${checkin!.sleepQuality ?? '-'}',
                  )
                : l10n.checkinPendingDesc,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (healthBiometrics != null &&
              healthBiometrics!.hasUsefulData) ...<Widget>[
            const SizedBox(height: 10),
            StatusPill(
              label: l10n.healthConnectSyncedBadge,
              color: colors.readinessGreen,
              icon: Icons.watch_outlined,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.healthConnectBiometricsSummary(
                healthBiometrics!.sleepHours != null
                    ? '${healthBiometrics!.sleepHours!.toStringAsFixed(1)}h'
                    : '--',
                healthBiometrics!.restingHeartRateBpm != null
                    ? '${healthBiometrics!.restingHeartRateBpm!.round()} bpm'
                    : '--',
                healthBiometrics!.hrvRmssdMs != null
                    ? '${healthBiometrics!.hrvRmssdMs!.round()} ms'
                    : '--',
              ),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetricBox(
                  icon: Icons.bedtime_outlined,
                  label: l10n.checkinMetricSleep,
                  value: sleepText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  icon: Icons.bolt_outlined,
                  label: l10n.checkinMetricEnergy,
                  value: energyText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  icon: Icons.psychology_outlined,
                  label: l10n.checkinMetricStress,
                  value: stressText,
                ),
              ),
            ],
          ),
          if (checkin != null && checkin!.soreMuscles.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: checkin!.soreMuscles
                  .map(
                    (muscle) => StatusPill(
                      label: LocalizedTagHelpers.soreMuscleLabel(muscle, l10n),
                      color: colors.readinessYellow,
                      icon: Icons.healing_outlined,
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: isCompleted
                ? OutlinedButton.icon(
                    onPressed: onStartCheckin,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(l10n.checkinUpdateBtn),
                  )
                : FilledButton.icon(
                    onPressed: onStartCheckin,
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(l10n.checkinStartBtn),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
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
