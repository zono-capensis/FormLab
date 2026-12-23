import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';
import 'exercise_card.dart';

/// Panel deslizable de postura, técnica y metadatos del ejercicio.
class ExerciseDetailSheet extends StatelessWidget {
  const ExerciseDetailSheet({
    super.key,
    required this.exercise,
  });

  final Exercise exercise;

  /// Abre el panel de técnica como `ModalBottomSheet` sin salir de la vista actual.
  static Future<void> show(BuildContext context, Exercise exercise) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExerciseDetailSheet(exercise: exercise),
    );
  }

  Future<void> _openTechniqueVideo(BuildContext context) async {
    final rawUrl = exercise.videoUrl;
    if (rawUrl == null || rawUrl.isEmpty) {
      return;
    }

    final uri = Uri.tryParse(rawUrl);
    var launched = false;
    if (uri != null) {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        launched = false;
      }
    }

    if (!launched && context.mounted) {
      await _showVideoLinkFallbackDialog(context, rawUrl);
    }
  }

  Future<void> _showVideoLinkFallbackDialog(
    BuildContext context,
    String url,
  ) {
    final l10n = context.l10n;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.detailVideoDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.detailVideoDialogBody(exercise.name)),
              const SizedBox(height: 12),
              SelectableText(
                url,
                style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                      color: Theme.of(dialogContext).colorScheme.primary,
                    ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(l10n.commonLinkCopied),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
              child: Text(l10n.commonCopyLink),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonClose),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final fatigueColor = ExerciseVisualHelpers.colorForFatigue(
      exercise.fatigueLevel,
      colors,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.52,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: colors.cardBorder),
              left: BorderSide(color: colors.cardBorder),
              right: BorderSide(color: colors.cardBorder),
            ),
          ),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.detailEyebrow,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            exercise.localizedName(
                              Localizations.localeOf(context).languageCode,
                            ),
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.commonClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  children: <Widget>[
                    _VisualTechniqueStage(exercise: exercise),
                    const SizedBox(height: 14),
                    Text(
                      exercise.localizedDescription(
                        Localizations.localeOf(context).languageCode,
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        StatusPill(
                          label: exercise.equipment.localizedLabel(l10n),
                          color: colorScheme.secondary,
                          icon: ExerciseVisualHelpers.iconForEquipment(
                            exercise.equipment,
                          ),
                        ),
                        StatusPill(
                          label: exercise.environment.localizedLabel(l10n),
                          color: colorScheme.secondary,
                          icon: ExerciseVisualHelpers.iconForEnvironment(
                            exercise.environment,
                          ),
                        ),
                        StatusPill(
                          label: exercise.impactLevel.localizedLabel(l10n),
                          color: exercise.impactLevel == ImpactLevel.low
                              ? colors.readinessGreen
                              : exercise.impactLevel == ImpactLevel.medium
                                  ? colors.readinessYellow
                                  : colors.readinessRed,
                          icon: Icons.health_and_safety_outlined,
                        ),
                        StatusPill(
                          label: exercise.movementPattern.localizedLabel(l10n),
                          color: colorScheme.primary,
                          icon: ExerciseVisualHelpers.iconForPattern(
                            exercise.movementPattern,
                          ),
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
                    if (exercise.jointFriendlyTags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: exercise.jointFriendlyTags
                            .map(
                              (tag) => _JointFriendlyChip(
                                label: LocalizedTagHelpers.jointTagLabel(
                                  tag,
                                  l10n,
                                ),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SectionHeader(title: l10n.detailPostureCuesTitle),
                    const SizedBox(height: 10),
                    SectionCard(
                      child: Column(
                        children: <Widget>[
                          for (var i = 0; i < exercise.postureCues.length; i++) ...<Widget>[
                            if (i > 0) const Divider(height: 20),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Container(
                                  width: 24,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withValues(
                                      alpha: 0.16,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    exercise.postureCues[i],
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _CommonMistakeBox(
                      mistake: exercise.commonMistake,
                      warningColor: colors.readinessRed,
                      accentColor: colors.readinessYellow,
                    ),
                    if (exercise.videoUrl != null &&
                        exercise.videoUrl!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _openTechniqueVideo(context),
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: Text(l10n.detailWatchVideoBtn),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Zona visual superior preparada para GIF/WebP con fallback técnico limpio.
class _VisualTechniqueStage extends StatelessWidget {
  const _VisualTechniqueStage({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final mediaAsset = exercise.mediaAsset;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            colorScheme.surfaceContainer,
            colorScheme.surfaceContainerHigh,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: mediaAsset != null && mediaAsset.isNotEmpty
          ? Image.asset(
              mediaAsset,
              height: 196,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  _VisualStagePlaceholder(exercise: exercise),
            )
          : _VisualStagePlaceholder(exercise: exercise),
    );
  }
}

class _VisualStagePlaceholder extends StatelessWidget {
  const _VisualStagePlaceholder({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusPill(
                label: l10n.detailVisualBadge,
                color: colorScheme.primary,
                icon: Icons.animation_rounded,
              ),
              const Spacer(),
              Text(
                exercise.movementPattern.localizedLabel(l10n),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(
                ExerciseVisualHelpers.iconForEquipment(exercise.equipment),
                size: 32,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _MuscleIndicatorChip(
                prefix: l10n.detailPrimaryMusclePrefix,
                label: exercise.primaryMuscle.localizedLabel(l10n),
                highlighted: true,
              ),
              for (final muscle in exercise.secondaryMuscles)
                _MuscleIndicatorChip(
                  prefix: 'Secundario',
                  label: muscle,
                  highlighted: false,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MuscleIndicatorChip extends StatelessWidget {
  const _MuscleIndicatorChip({
    required this.prefix,
    required this.label,
    required this.highlighted,
  });

  final String prefix;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted
              ? colorScheme.primary.withValues(alpha: 0.45)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        highlighted ? '$prefix: $label' : label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: highlighted
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _JointFriendlyChip extends StatelessWidget {
  const _JointFriendlyChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FormLabColors>()!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.readinessGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colors.readinessGreen.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.verified_user_outlined,
            size: 13,
            color: colors.readinessGreen,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.readinessGreen,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommonMistakeBox extends StatelessWidget {
  const _CommonMistakeBox({
    required this.mistake,
    required this.warningColor,
    required this.accentColor,
  });

  final String mistake;
  final Color warningColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = Color.lerp(warningColor, accentColor, 0.35)!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint.withValues(alpha: 0.42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.warning_amber_rounded,
            color: tint,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.l10n.detailCommonMistakeTitle,
                  style: theme.textTheme.titleSmall?.copyWith(color: tint),
                ),
                const SizedBox(height: 4),
                Text(
                  mistake,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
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
