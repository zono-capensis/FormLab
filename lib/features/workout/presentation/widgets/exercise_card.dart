import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';

/// Helpers visuales reutilizables para iconos y colores de ejercicios.
abstract final class ExerciseVisualHelpers {
  static IconData iconForEquipment(EquipmentType equipment) {
    return switch (equipment) {
      EquipmentType.barbell => Icons.fitness_center_rounded,
      EquipmentType.dumbbells => Icons.sports_gymnastics_rounded,
      EquipmentType.cable => Icons.cable_rounded,
      EquipmentType.machine => Icons.precision_manufacturing_outlined,
      EquipmentType.bodyweight => Icons.accessibility_new_rounded,
      EquipmentType.band => Icons.linear_scale_rounded,
      EquipmentType.kettlebell => Icons.sports_handball_rounded,
    };
  }

  static IconData iconForPattern(MovementPattern pattern) {
    return switch (pattern) {
      MovementPattern.horizontalPush => Icons.east_rounded,
      MovementPattern.verticalPush => Icons.north_rounded,
      MovementPattern.horizontalPull => Icons.west_rounded,
      MovementPattern.verticalPull => Icons.south_rounded,
      MovementPattern.kneeDominant => Icons.directions_walk_rounded,
      MovementPattern.hipHinge => Icons.swap_vert_rounded,
      MovementPattern.core => Icons.shield_outlined,
      MovementPattern.isolation => Icons.track_changes_rounded,
      MovementPattern.lowImpactCardio => Icons.directions_run_rounded,
    };
  }

  static Color colorForDifficulty(
    ExerciseDifficulty difficulty,
    FormLabColors colors,
  ) {
    return switch (difficulty) {
      ExerciseDifficulty.beginner => colors.readinessGreen,
      ExerciseDifficulty.intermediate => colors.readinessYellow,
      ExerciseDifficulty.advanced => colors.readinessRed,
    };
  }

  static IconData iconForEnvironment(ExerciseEnvironment environment) {
    return switch (environment) {
      ExerciseEnvironment.gym => Icons.fitness_center_rounded,
      ExerciseEnvironment.park => Icons.park_outlined,
      ExerciseEnvironment.home => Icons.home_outlined,
      ExerciseEnvironment.pool => Icons.pool_rounded,
    };
  }

  static Color colorForFatigue(FatigueLevel fatigue, FormLabColors colors) {
    return switch (fatigue) {
      FatigueLevel.low => colors.readinessGreen,
      FatigueLevel.medium => colors.readinessYellow,
      FatigueLevel.high => colors.readinessRed,
    };
  }
}

/// Tarjeta limpia de ejercicio para el explorador del catálogo.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({super.key, required this.exercise, required this.onTap});

  final Exercise exercise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final langCode = Localizations.localeOf(context).languageCode;
    final fatigueColor = ExerciseVisualHelpers.colorForFatigue(
      exercise.fatigueLevel,
      colors,
    );

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color:
                      (exercise.environment == ExerciseEnvironment.pool
                              ? colorScheme.secondary
                              : colorScheme.primary)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  exercise.environment == ExerciseEnvironment.pool
                      ? Icons.pool_rounded
                      : ExerciseVisualHelpers.iconForEquipment(
                          exercise.equipment,
                        ),
                  color: exercise.environment == ExerciseEnvironment.pool
                      ? colorScheme.secondary
                      : colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      exercise.localizedName(langCode),
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StatusPill(
                          label: exercise.primaryMuscle.localizedLabel(l10n),
                          color: colorScheme.primary,
                        ),
                        _CompactMetaBadge(
                          icon: ExerciseVisualHelpers.iconForEquipment(
                            exercise.equipment,
                          ),
                          label: exercise.equipment.localizedLabel(l10n),
                        ),
                        _CompactMetaBadge(
                          icon: ExerciseVisualHelpers.iconForEnvironment(
                            exercise.environment,
                          ),
                          label: exercise.environment.localizedLabel(l10n),
                        ),
                        StatusPill(
                          label: l10n.exerciseFatigueBadge(
                            exercise.fatigueLevel.localizedLabel(l10n),
                          ),
                          color: fatigueColor,
                          icon: Icons.bolt_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactMetaBadge extends StatelessWidget {
  const _CompactMetaBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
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
