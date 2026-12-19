import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/section_card.dart';

/// Tarjeta placeholder para el Check-in matutino en estado inicial.
class MorningCheckinCard extends StatelessWidget {
  const MorningCheckinCard({
    super.key,
    required this.onStartCheckin,
  });

  final VoidCallback onStartCheckin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
                label: 'Pendiente',
                color: colorScheme.secondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Registra horas de sueño, energía percibida y fatiga muscular en '
            'menos de 20 segundos.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: <Widget>[
              Expanded(
                child: _InitialMetricBox(
                  icon: Icons.bedtime_outlined,
                  label: 'Sueño',
                  value: '-- h',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _InitialMetricBox(
                  icon: Icons.bolt_outlined,
                  label: 'Energía',
                  value: '-- / 5',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _InitialMetricBox(
                  icon: Icons.accessibility_new_outlined,
                  label: 'Fatiga',
                  value: '-- / 5',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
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

class _InitialMetricBox extends StatelessWidget {
  const _InitialMetricBox({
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
