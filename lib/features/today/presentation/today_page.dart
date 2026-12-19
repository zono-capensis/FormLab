import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import 'widgets/morning_checkin_card.dart';
import 'widgets/readiness_card.dart';

/// Pestaña **Hoy**: resumen diario con check-in matutino y semáforo de readiness.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'El registro interactivo de check-in y readiness se activará en la Fase 6. '
            'La tabla local daily_checkins ya está lista en SQLite.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        _DailyGreetingBanner(theme: theme),
        const SizedBox(height: 16),
        const ReadinessCard(),
        const SizedBox(height: 16),
        MorningCheckinCard(
          onStartCheckin: () => _showComingSoon(context),
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Resumen del día'),
        const SizedBox(height: 10),
        ModulePlaceholderCard(
          icon: Icons.auto_awesome_outlined,
          title: 'Plan adaptativo de hoy',
          description:
              'Aquí verás tu sesión sugerida según tu readiness diario, pausas '
              'de movilidad recomendadas y enlace rápido post-entreno con Macrolab y ChefIA.',
          accentColor: colors.mobilityAccent,
          phaseTag: 'Fases 3 – 8',
          highlights: const <String>[
            'Sesión sugerida',
            'Micro-pausa postural',
            'Sync Macrolab',
          ],
        ),
      ],
    );
  }
}

class _DailyGreetingBanner extends StatelessWidget {
  const _DailyGreetingBanner({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'PANEL DIARIO',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Listo para medir tu rendimiento',
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
