import 'package:material_ui/material_ui.dart';

import '../../../../core/ai/gemini_coach_service.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/profile/body_composition_classifier.dart';
import '../../../../core/profile/user_body_profile.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';
import '../../domain/exercise_adaptation_service.dart';
import '../../domain/exercise_equivalence_service.dart';
import 'exercise_card.dart';
import 'exercise_detail_sheet.dart';

/// Resultado devuelto al confirmar un reemplazo de ejercicio en vivo.
class ExerciseSwapResult {
  const ExerciseSwapResult({
    required this.replacement,
    required this.updateRoutine,
    required this.reason,
  });

  final Exercise replacement;
  final bool updateRoutine;
  final SwapReason reason;
}

/// Panel deslizable para reemplazar un ejercicio en vivo con alternativas offline.
class ExerciseSwapSheet extends StatefulWidget {
  const ExerciseSwapSheet({
    super.key,
    required this.currentExercise,
    required this.catalog,
    this.excludeExerciseIds = const <String>{},
    this.canUpdateRoutine = false,
    this.jointSafeMode = false,
    this.recommendationStrategy,
    this.bodyProfile,
    this.initialEnvironment,
    this.adaptationService = const ExerciseAdaptationService(),
    this.equivalenceService = const ExerciseEquivalenceService(),
    this.coachService,
  });

  final Exercise currentExercise;
  final List<Exercise> catalog;
  final Set<String> excludeExerciseIds;
  final bool canUpdateRoutine;
  final bool jointSafeMode;
  final ExerciseRecommendationStrategy? recommendationStrategy;
  final UserBodyProfile? bodyProfile;
  final ExerciseEnvironment? initialEnvironment;
  final ExerciseAdaptationService adaptationService;
  final ExerciseEquivalenceService equivalenceService;
  final GeminiCoachService? coachService;

  static Future<ExerciseSwapResult?> show(
    BuildContext context, {
    required Exercise currentExercise,
    required List<Exercise> catalog,
    Set<String> excludeExerciseIds = const <String>{},
    bool canUpdateRoutine = false,
    bool jointSafeMode = false,
    ExerciseRecommendationStrategy? recommendationStrategy,
    UserBodyProfile? bodyProfile,
    ExerciseEnvironment? initialEnvironment,
    GeminiCoachService? coachService,
  }) {
    return showModalBottomSheet<ExerciseSwapResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExerciseSwapSheet(
        currentExercise: currentExercise,
        catalog: catalog,
        excludeExerciseIds: excludeExerciseIds,
        canUpdateRoutine: canUpdateRoutine,
        jointSafeMode: jointSafeMode,
        recommendationStrategy: recommendationStrategy,
        bodyProfile: bodyProfile,
        initialEnvironment: initialEnvironment,
        coachService: coachService,
      ),
    );
  }

  @override
  State<ExerciseSwapSheet> createState() => _ExerciseSwapSheetState();
}

class _ExerciseSwapSheetState extends State<ExerciseSwapSheet> {
  SwapReason _selectedReason = SwapReason.equipmentUnavailable;
  ExerciseEnvironment? _selectedEnvironment;
  EquipmentType? _selectedEquipment;
  bool _updateRoutine = false;
  late final GeminiCoachService _coachService;

  String? _explainedExerciseId;
  CoachAdvice? _explanation;
  bool _loadingExplanation = false;

  @override
  void initState() {
    super.initState();
    _coachService = widget.coachService ?? GeminiCoachService();
    _selectedEnvironment = widget.initialEnvironment;
    if (widget.adaptationService.shouldWarnJointImpact(
      widget.currentExercise,
      jointSafeMode:
          widget.jointSafeMode ||
          (widget.bodyProfile?.shouldProtectJoints ?? false),
      recommendationStrategy: widget.recommendationStrategy,
    )) {
      _selectedReason = SwapReason.kneeFriendly;
    }
  }

  List<ExerciseEquivalence> _equivalentsFor(String languageCode) =>
      widget.equivalenceService.findEquivalents(
        current: widget.currentExercise,
        catalog: widget.catalog,
        reason: _selectedReason,
        excludeExerciseIds: widget.excludeExerciseIds,
        preferredEnvironment: _selectedEnvironment,
        strictEnvironment: _selectedEnvironment != null,
        availableEquipment: _selectedEquipment != null
            ? <EquipmentType>{_selectedEquipment!}
            : null,
        jointSafeMode: widget.jointSafeMode,
        recommendationStrategy: widget.recommendationStrategy,
        bodyProfile: widget.bodyProfile,
        languageCode: languageCode,
      );

  Future<void> _askWhy(Exercise candidate) async {
    setState(() {
      _explainedExerciseId = candidate.id;
      _loadingExplanation = true;
      _explanation = null;
    });
    final advice = await _coachService.explainExerciseSwap(
      original: widget.currentExercise,
      replacement: candidate,
      reason: _selectedReason,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _loadingExplanation = false;
      _explanation = advice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final langCode = Localizations.localeOf(context).languageCode;
    final suggestions = _equivalentsFor(langCode);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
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
                            l10n.swapEyebrow,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.swapTitle(
                              widget.currentExercise.localizedName(langCode),
                            ),
                            style: theme.textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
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
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: <Widget>[
                    for (
                      var i = 0;
                      i < SwapReason.values.length;
                      i++
                    ) ...<Widget>[
                      if (i > 0) const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(SwapReason.values[i].localizedLabel(l10n)),
                        selected: _selectedReason == SwapReason.values[i],
                        onSelected: (_) {
                          setState(() {
                            _selectedReason = SwapReason.values[i];
                            _explanation = null;
                            _explainedExerciseId = null;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _selectedReason.localizedDescription(l10n),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: <Widget>[
                    FilterChip(
                      label: Text(l10n.commonAll),
                      selected: _selectedEnvironment == null,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setState(() => _selectedEnvironment = null);
                      },
                    ),
                    for (final env in ExerciseEnvironment.values) ...<Widget>[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(env.localizedLabel(l10n)),
                        selected: _selectedEnvironment == env,
                        visualDensity: VisualDensity.compact,
                        onSelected: (selected) {
                          setState(
                            () => _selectedEnvironment = selected ? env : null,
                          );
                        },
                      ),
                    ],
                    const SizedBox(width: 10),
                    for (final equip in EquipmentType.values) ...<Widget>[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(equip.localizedLabel(l10n)),
                        selected: _selectedEquipment == equip,
                        visualDensity: VisualDensity.compact,
                        onSelected: (selected) {
                          setState(
                            () => _selectedEquipment = selected ? equip : null,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (widget.jointSafeMode)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.readinessYellow.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.readinessYellow.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.health_and_safety_outlined,
                          size: 18,
                          color: colors.readinessYellow,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.swapJointSafeBanner,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (widget.canUpdateRoutine)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: SegmentedButton<bool>(
                    segments: <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        icon: const Icon(Icons.today_outlined, size: 16),
                        label: Text(l10n.swapTodayOnly),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: const Icon(Icons.update_rounded, size: 16),
                        label: Text(l10n.swapUpdateRoutine),
                      ),
                    ],
                    selected: <bool>{_updateRoutine},
                    onSelectionChanged: (selection) {
                      setState(() => _updateRoutine = selection.first);
                    },
                  ),
                ),
              const Divider(),
              Expanded(
                child: suggestions.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.swapNoAlternatives,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: suggestions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final suggestion = suggestions[index];
                          final candidate = suggestion.exercise;
                          final fatigueColor =
                              ExerciseVisualHelpers.colorForFatigue(
                                candidate.fatigueLevel,
                                colors,
                              );
                          final isExplained =
                              _explainedExerciseId == candidate.id;

                          return SectionCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            candidate.localizedName(
                                              Localizations.localeOf(context)
                                                  .languageCode,
                                            ),
                                            style: theme.textTheme.titleSmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            suggestion.reasonSummary,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l10n.pickerViewTechniqueTooltip,
                                      onPressed: () => ExerciseDetailSheet.show(
                                        context,
                                        candidate,
                                      ),
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    StatusPill(
                                      label: candidate.equipment.localizedLabel(
                                        l10n,
                                      ),
                                      color: colorScheme.secondary,
                                      icon:
                                          ExerciseVisualHelpers.iconForEquipment(
                                            candidate.equipment,
                                          ),
                                    ),
                                    StatusPill(
                                      label: candidate.environment
                                          .localizedLabel(l10n),
                                      color: colorScheme.secondary,
                                      icon:
                                          ExerciseVisualHelpers.iconForEnvironment(
                                            candidate.environment,
                                          ),
                                    ),
                                    StatusPill(
                                      label: candidate.impactLevel
                                          .localizedLabel(l10n),
                                      color:
                                          candidate.impactLevel ==
                                              ImpactLevel.low
                                          ? colors.readinessGreen
                                          : candidate.impactLevel ==
                                                ImpactLevel.medium
                                          ? colors.readinessYellow
                                          : colors.readinessRed,
                                      icon: Icons.health_and_safety_outlined,
                                    ),
                                    StatusPill(
                                      label: l10n.exerciseFatigueBadge(
                                        candidate.fatigueLevel.localizedLabel(
                                          l10n,
                                        ),
                                      ),
                                      color: fatigueColor,
                                      icon: Icons.bolt_rounded,
                                    ),
                                    if (_selectedReason.jointTag != null &&
                                        candidate.jointFriendlyTags.contains(
                                          _selectedReason.jointTag,
                                        ))
                                      StatusPill(
                                        label:
                                            LocalizedTagHelpers.jointTagLabel(
                                              _selectedReason.jointTag!,
                                              l10n,
                                            ),
                                        color: colors.readinessGreen,
                                        icon: Icons.verified_user_outlined,
                                      ),
                                  ],
                                ),
                                if (isExplained) ...<Widget>[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: _loadingExplanation
                                        ? const LinearProgressIndicator()
                                        : Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              if (_explanation !=
                                                  null) ...<Widget>[
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: <Widget>[
                                                    StatusPill(
                                                      label: _explanation!
                                                          .sourceLabel,
                                                      color:
                                                          _explanation!.fromAi
                                                          ? colorScheme.primary
                                                          : colorScheme
                                                                .secondary,
                                                      icon: _explanation!.fromAi
                                                          ? Icons.auto_awesome
                                                          : Icons
                                                                .offline_bolt_outlined,
                                                    ),
                                                    if (_explanation!.fromAi &&
                                                        _explanation!
                                                                .modelUsed !=
                                                            null &&
                                                        _explanation!
                                                            .modelUsed!
                                                            .isNotEmpty)
                                                      Text(
                                                        _explanation!
                                                            .modelUsed!,
                                                        style: theme
                                                            .textTheme
                                                            .labelSmall
                                                            ?.copyWith(
                                                              color: colorScheme
                                                                  .onSurfaceVariant,
                                                            ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  _explanation!.message,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(height: 1.4),
                                                ),
                                              ],
                                            ],
                                          ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: <Widget>[
                                    TextButton.icon(
                                      onPressed: () => _askWhy(candidate),
                                      icon: const Icon(
                                        Icons.auto_awesome_outlined,
                                        size: 16,
                                      ),
                                      label: Text(l10n.swapAskWhy),
                                    ),
                                    const Spacer(),
                                    FilledButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).pop(
                                          ExerciseSwapResult(
                                            replacement: candidate,
                                            updateRoutine: _updateRoutine,
                                            reason: _selectedReason,
                                          ),
                                        );
                                      },
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 38),
                                      ),
                                      icon: const Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 18,
                                      ),
                                      label: Text(l10n.swapUseReplacement),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
