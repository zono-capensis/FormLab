import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../ecosystem/macrolab_profile_sync_service.dart';
import '../l10n/l10n_extensions.dart';
import '../theme/app_colors.dart';
import 'body_composition_classifier.dart';
import 'user_body_profile.dart';

/// Helpers bilingües y diálogo reutilizable para composición corporal y sync MacroLab.
abstract final class BodyCompositionUiHelper {
  static String goalLabel(TrainingGoal goal, AppLocalizations l10n) {
    return switch (goal) {
      TrainingGoal.fatLoss => l10n.trainingGoalFatLoss,
      TrainingGoal.recomposition => l10n.trainingGoalRecomposition,
      TrainingGoal.muscleGain => l10n.trainingGoalMuscleGain,
      TrainingGoal.maintenance => l10n.trainingGoalMaintenance,
    };
  }

  static String muscleLevelLabel(MuscleLevel level, AppLocalizations l10n) {
    return switch (level) {
      MuscleLevel.beginner => l10n.muscleLevelBeginner,
      MuscleLevel.intermediate => l10n.muscleLevelIntermediate,
      MuscleLevel.advanced => l10n.muscleLevelAdvanced,
    };
  }

  static String selfCompLabel(
    SelfAssessedBodyComp comp,
    AppLocalizations l10n,
  ) {
    return switch (comp) {
      SelfAssessedBodyComp.leanAthletic => l10n.bodyCompLeanAthletic,
      SelfAssessedBodyComp.average => l10n.bodyCompAverage,
      SelfAssessedBodyComp.highBodyFat => l10n.bodyCompHighFat,
    };
  }

  static String strategyLabel(
    ExerciseRecommendationStrategy strategy,
    AppLocalizations l10n,
  ) {
    return switch (strategy) {
      ExerciseRecommendationStrategy.lowImpactJointSafe =>
        l10n.profileStrategyLowImpact,
      ExerciseRecommendationStrategy.recompositionControlled =>
        l10n.profileStrategyRecomp,
      ExerciseRecommendationStrategy.hypertrophyHeavyCompounds =>
        l10n.profileStrategyHypertrophy,
      ExerciseRecommendationStrategy.standard => l10n.profileStrategyStandard,
    };
  }

  static String formatSyncTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  static String buildAdaptationBannerText(
    UserBodyProfile profile,
    AppLocalizations l10n,
  ) {
    final assessment = profile.compositionAssessment;
    final goalText = profile.trainingGoal != null
        ? goalLabel(profile.trainingGoal!, l10n)
        : switch (assessment.tier) {
            BodyCompositionTier.highFatOverweight => l10n.bodyCompHighFat,
            BodyCompositionTier.leanMuscular => l10n.bodyCompLeanAthletic,
            BodyCompositionTier.recompositionBalanced =>
              l10n.trainingGoalRecomposition,
            BodyCompositionTier.unclassified => l10n.trainingGoalMaintenance,
          };
    final strategyText = strategyLabel(assessment.strategy, l10n);

    return profile.isSyncedFromMacroLab
        ? l10n.profileAdaptedFromMacroLabBanner(goalText, strategyText)
        : l10n.profileAdaptedBanner(goalText, strategyText);
  }

  /// Abre el modal para pegar JSON o enlace `formlab://profile?...` de MacroLab.
  /// Devuelve el perfil fusionado si el usuario confirmó la importación.
  static Future<UserBodyProfile?> showMacroLabImportDialog(
    BuildContext context, {
    required UserBodyProfile currentProfile,
    required MacroLabProfileSyncService syncService,
  }) async {
    final parsedPayload = await showDialog<MacroLabProfilePayload>(
      context: context,
      builder: (_) => _MacroLabImportDialog(syncService: syncService),
    );
    if (parsedPayload == null || !context.mounted) {
      return null;
    }

    return confirmAndMergePayload(
      context,
      currentProfile: currentProfile,
      payload: parsedPayload,
      syncService: syncService,
    );
  }

  /// Evalúa un payload entrante (JSON o Deep Link) y solicita confirmación
  /// explícita si los datos locales son más recientes (o si llegó por Deep Link).
  static Future<UserBodyProfile?> confirmAndMergePayload(
    BuildContext context, {
    required UserBodyProfile currentProfile,
    required MacroLabProfilePayload payload,
    required MacroLabProfileSyncService syncService,
    bool alwaysConfirm = false,
  }) async {
    final l10n = context.l10n;
    final preview = syncService.evaluateImport(
      currentProfile: currentProfile,
      payload: payload,
    );

    if (preview.localIsNewer || alwaysConfirm) {
      final summaryParts = <String>[
        if (payload.bodyWeightKg != null)
          '${payload.bodyWeightKg!.toStringAsFixed(1)} kg',
        if (payload.heightCm != null)
          '${payload.heightCm!.toStringAsFixed(0)} cm',
        if (payload.bodyFatPercent != null)
          '${payload.bodyFatPercent!.toStringAsFixed(1)}% BF',
        if (payload.goal != null) goalLabel(payload.goal!, l10n),
        if (payload.muscleLevel != null)
          muscleLevelLabel(payload.muscleLevel!, l10n),
      ];

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              preview.localIsNewer
                  ? l10n.macrolabImportNewerLocalTitle
                  : l10n.macrolabDeepLinkIncomingTitle,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  preview.localIsNewer
                      ? l10n.macrolabImportNewerLocalDesc
                      : l10n.macrolabImportDialogDesc,
                ),
                if (summaryParts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    summaryParts.join(' · '),
                    style: Theme.of(dialogContext).textTheme.titleSmall,
                  ),
                ],
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  preview.localIsNewer
                      ? l10n.macrolabImportKeepLocalBtn
                      : l10n.commonCancel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  preview.localIsNewer
                      ? l10n.macrolabImportOverwriteBtn
                      : l10n.macrolabImportApplyBtn,
                ),
              ),
            ],
          );
        },
      );
      if (confirmed != true) {
        return null;
      }
    }

    return preview.mergedProfile;
  }
}

/// Diálogo con ciclo de vida propio para evitar disponer el `TextEditingController`
/// antes de que termine la animación de cierre del modal.
class _MacroLabImportDialog extends StatefulWidget {
  const _MacroLabImportDialog({required this.syncService});

  final MacroLabProfileSyncService syncService;

  @override
  State<_MacroLabImportDialog> createState() => _MacroLabImportDialogState();
}

class _MacroLabImportDialogState extends State<_MacroLabImportDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.macrolabImportDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.macrolabImportDialogDesc,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: InputDecoration(
                hintText:
                    '{"source":"macrolab","bodyWeightKg":82,"heightCm":176,"bodyFatPercent":22,"goal":"recomposition"}',
                errorText: _errorText,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          onPressed: () {
            final parsed = widget.syncService.parseInput(_controller.text);
            if (parsed == null) {
              setState(() {
                _errorText = l10n.macrolabImportInvalidMsg;
              });
              return;
            }
            Navigator.of(context).pop(parsed);
          },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(l10n.macrolabImportApplyBtn),
        ),
      ],
    );
  }
}

/// Banner compacto informativo que explica la adaptación según el perfil corporal.
class BodyCompositionBanner extends StatelessWidget {
  const BodyCompositionBanner({
    super.key,
    required this.profile,
    this.showDetails = true,
  });

  final UserBodyProfile profile;
  final bool showDetails;

  @override
  Widget build(BuildContext context) {
    if (!profile.hasCompositionData) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final assessment = profile.compositionAssessment;

    final accent = switch (assessment.strategy) {
      ExerciseRecommendationStrategy.lowImpactJointSafe =>
        colors.readinessYellow,
      ExerciseRecommendationStrategy.hypertrophyHeavyCompounds =>
        colors.readinessGreen,
      ExerciseRecommendationStrategy.recompositionControlled =>
        colorScheme.primary,
      ExerciseRecommendationStrategy.standard => colorScheme.secondary,
    };

    final icon = switch (assessment.strategy) {
      ExerciseRecommendationStrategy.lowImpactJointSafe =>
        Icons.health_and_safety_outlined,
      ExerciseRecommendationStrategy.hypertrophyHeavyCompounds =>
        Icons.fitness_center_rounded,
      ExerciseRecommendationStrategy.recompositionControlled =>
        Icons.tune_rounded,
      ExerciseRecommendationStrategy.standard => Icons.person_outline_rounded,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  BodyCompositionUiHelper.buildAdaptationBannerText(
                    profile,
                    l10n,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (showDetails && assessment.isHighBmiMuscularOverride) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    l10n.profileHighBmiMuscularNote,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ] else if (showDetails &&
                    assessment.recommendLowImpact) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    l10n.profileLowImpactCardioHint,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
