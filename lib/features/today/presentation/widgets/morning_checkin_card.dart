import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';

/// Tarjeta del Check-in matutino (estado pendiente o métricas del día registradas).
class MorningCheckinCard extends StatelessWidget {
  const MorningCheckinCard({
    super.key,
    required this.onStartCheckin,
    this.checkin,
  });

  final VoidCallback onStartCheckin;
  final DailyCheckin? checkin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final isCompleted =
        checkin != null && checkin!.readinessStatus != ReadinessLevel.pending;

    final sleepText = checkin?.sleepHours != null
        ? '${checkin!.sleepHours!.toStringAsFixed(1)} h'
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
                  'Check-in matutino',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: isCompleted ? 'Completado' : 'Pendiente',
                color:
                    isCompleted ? colors.readinessGreen : colorScheme.secondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isCompleted
                ? 'Registro de hoy guardado (${checkin!.sleepQuality ?? '-'}★ calidad de sueño). Puedes ajustarlo en cualquier momento.'
                : 'Registra horas de sueño, calidad, energía y estrés en 10 segundos para calcular tu readiness.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetricBox(
                  icon: Icons.bedtime_outlined,
                  label: 'Sueño',
                  value: sleepText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  icon: Icons.bolt_outlined,
                  label: 'Energía',
                  value: energyText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricBox(
                  icon: Icons.psychology_outlined,
                  label: 'Estrés',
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
                      label: muscle,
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
                    label: const Text('Actualizar check-in de hoy'),
                  )
                : FilledButton.icon(
                    onPressed: onStartCheckin,
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('Registrar check-in diario'),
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
