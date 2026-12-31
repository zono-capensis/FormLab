import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widget/home_widget_sync_service.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/exercise_seed.dart';
import '../data/mesocycle_repository.dart';
import '../data/routine_repository.dart';
import '../domain/exercise.dart';
import '../domain/mesocycle.dart';
import '../domain/preset_program.dart';
import '../domain/preset_program_catalog.dart';
import '../domain/preset_program_service.dart';
import '../domain/routine.dart';
import 'widgets/exercise_card.dart';
import 'widgets/exercise_detail_sheet.dart';

/// Catálogo interactivo de programas prediseñados con progresión automática
/// (`ProgressionEngineService`) y adaptación de bajo impacto (`ExerciseEquivalenceService`).
class PresetProgramsPage extends StatefulWidget {
  const PresetProgramsPage({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.mesocycleRepository,
    this.userProfileRepository,
    this.homeWidgetSyncService,
    this.programService = const PresetProgramService(),
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final MesocycleRepository? mesocycleRepository;
  final UserProfileRepository? userProfileRepository;
  final HomeWidgetSyncService? homeWidgetSyncService;
  final PresetProgramService programService;

  @override
  State<PresetProgramsPage> createState() => _PresetProgramsPageState();
}

class _PresetProgramsPageState extends State<PresetProgramsPage> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final MesocycleRepository _mesocycleRepository;
  late final UserProfileRepository _userProfileRepository;

  List<Exercise> _catalog = initialExerciseSeed;
  UserBodyProfile _userProfile = const UserBodyProfile();
  Mesocycle? _activeMesocycle;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _mesocycleRepository = widget.mesocycleRepository ?? MesocycleRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait<Object?>(<Future<Object?>>[
      _exerciseRepository.getExercises(),
      _userProfileRepository.getProfile(),
      _mesocycleRepository.getActiveMesocycle(),
    ]);
    if (!mounted) {
      return;
    }
    final exercises = results[0]! as List<Exercise>;
    setState(() {
      _catalog = exercises.isNotEmpty ? exercises : initialExerciseSeed;
      _userProfile = results[1]! as UserBodyProfile;
      _activeMesocycle = results[2] as Mesocycle?;
      _loading = false;
    });
  }

  bool _isActiveProgram(PresetProgram program, String langCode) {
    final active = _activeMesocycle;
    if (active == null || !active.isActive) {
      return false;
    }
    if (active.notes != null && active.notes!.contains(program.id)) {
      return true;
    }
    final normalizedActive = active.name.trim().toLowerCase();
    return normalizedActive == program.nameEs.toLowerCase() ||
        normalizedActive == program.nameEn.toLowerCase() ||
        normalizedActive == program.localizedName(langCode).toLowerCase();
  }

  Future<void> _openPreview(PresetProgram program) async {
    final result = await showModalBottomSheet<PresetProgramActivationResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PresetProgramPreviewSheet(
        program: program,
        catalog: _catalog,
        userProfile: _userProfile,
        programService: widget.programService,
        routineRepository: _routineRepository,
        mesocycleRepository: _mesocycleRepository,
      ),
    );

    if (result != null && mounted) {
      final l10n = context.l10n;
      final langCode = Localizations.localeOf(context).languageCode;
      if (widget.homeWidgetSyncService != null ||
          widget.routineRepository == null) {
        unawaited(
          (widget.homeWidgetSyncService ?? HomeWidgetSyncService.instance)
              .syncFromLocalData(languageCode: langCode),
        );
      }
      final programName = program.localizedName(langCode);
      final msg = result.substitutionsCount > 0
          ? l10n.presetProgramActivatedWithSwapsMsg(
              programName,
              result.substitutionsCount,
            )
          : l10n.presetProgramActivatedMsg(programName);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
        );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final langCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.presetProgramsTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: <Widget>[
                Text(
                  l10n.presetProgramsSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                if (_activeMesocycle != null &&
                    _activeMesocycle!.isActive) ...<Widget>[
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    borderColor: colorScheme.primary.withValues(alpha: 0.45),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.auto_graph_rounded,
                          color: colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.presetProgramActiveTag,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.presetProgramActiveBadge(
                                  _activeMesocycle!.currentWeek,
                                  _activeMesocycle!.totalWeeks,
                                  _activeMesocycle!.name,
                                ),
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                        ),
                        if (_activeMesocycle!.isDeloadWeek)
                          StatusPill(
                            label: l10n.presetProgramDeloadShort,
                            color: colors.readinessYellow,
                          ),
                      ],
                    ),
                  ),
                ],
                if (_userProfile.shouldProtectJoints) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.readinessGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.readinessGreen.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.health_and_safety_outlined,
                          color: colors.readinessGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.presetProgramJointSafeBanner,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                for (
                  var i = 0;
                  i < PresetProgramCatalog.programs.length;
                  i++
                ) ...<Widget>[
                  if (i > 0) const SizedBox(height: 12),
                  _PresetProgramCard(
                    program: PresetProgramCatalog.programs[i],
                    langCode: langCode,
                    isActive: _isActiveProgram(
                      PresetProgramCatalog.programs[i],
                      langCode,
                    ),
                    onTap: () => _openPreview(PresetProgramCatalog.programs[i]),
                  ),
                ],
              ],
            ),
    );
  }
}

class _PresetProgramCard extends StatelessWidget {
  const _PresetProgramCard({
    required this.program,
    required this.langCode,
    required this.isActive,
    required this.onTap,
  });

  final PresetProgram program;
  final String langCode;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final difficultyColor = ExerciseVisualHelpers.colorForDifficulty(
      program.difficulty,
      colors,
    );

    return Material(
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isActive
              ? colorScheme.primary.withValues(alpha: 0.65)
              : program.isLowImpactFocused
              ? colors.readinessGreen.withValues(alpha: 0.45)
              : colors.cardBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color:
                          (program.isLowImpactFocused
                                  ? colors.readinessGreen
                                  : colorScheme.primary)
                              .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      program.isLowImpactFocused
                          ? Icons.health_and_safety_outlined
                          : Icons.calendar_view_week_rounded,
                      color: program.isLowImpactFocused
                          ? colors.readinessGreen
                          : colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                program.localizedName(langCode),
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (isActive) ...<Widget>[
                              const SizedBox(width: 6),
                              StatusPill(
                                label: l10n.presetProgramActiveTag,
                                color: colorScheme.primary,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          program.localizedSubtitle(langCode),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                program.localizedDescription(langCode),
                style: theme.textTheme.bodySmall?.copyWith(height: 1.42),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  StatusPill(
                    label: program.difficulty.localizedLabel(l10n),
                    color: difficultyColor,
                    icon: Icons.signal_cellular_alt_rounded,
                  ),
                  StatusPill(
                    label: l10n.presetProgramWeeksBadge(program.durationWeeks),
                    color: colorScheme.primary,
                    icon: Icons.event_repeat_rounded,
                  ),
                  StatusPill(
                    label: l10n.presetProgramDaysBadge(program.daysPerWeek),
                    color: colorScheme.secondary,
                    icon: Icons.today_rounded,
                  ),
                  StatusPill(
                    label: program.goal.localizedLabel(l10n),
                    color: colorScheme.tertiary,
                  ),
                  StatusPill(
                    label: program.targetRirRange,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  if (program.includeDeloadWeek)
                    StatusPill(
                      label: l10n.presetProgramDeloadBadge,
                      color: colors.readinessYellow,
                      icon: Icons.spa_outlined,
                    ),
                  if (program.isLowImpactFocused)
                    StatusPill(
                      label: l10n.presetProgramLowImpactBadge,
                      color: colors.readinessGreen,
                      icon: Icons.verified_user_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(
                    l10n.presetProgramPreviewBtn,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetProgramPreviewSheet extends StatefulWidget {
  const _PresetProgramPreviewSheet({
    required this.program,
    required this.catalog,
    required this.userProfile,
    required this.programService,
    required this.routineRepository,
    required this.mesocycleRepository,
  });

  final PresetProgram program;
  final List<Exercise> catalog;
  final UserBodyProfile userProfile;
  final PresetProgramService programService;
  final RoutineRepository routineRepository;
  final MesocycleRepository mesocycleRepository;

  @override
  State<_PresetProgramPreviewSheet> createState() =>
      _PresetProgramPreviewSheetState();
}

class _PresetProgramPreviewSheetState
    extends State<_PresetProgramPreviewSheet> {
  late bool _adaptLowImpact;
  late int _highImpactCount;
  bool _activating = false;

  @override
  void initState() {
    super.initState();
    _highImpactCount = widget.programService.countHighImpactExercises(
      widget.program,
      widget.catalog,
    );
    _adaptLowImpact =
        _highImpactCount > 0 && widget.userProfile.shouldProtectJoints;
  }

  Future<void> _activate(PresetProgramActivationPlan plan) async {
    if (_activating) {
      return;
    }
    setState(() => _activating = true);
    try {
      final result = await widget.programService.activateProgram(
        plan: plan,
        routineRepository: widget.routineRepository,
        mesocycleRepository: widget.mesocycleRepository,
      );
      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _activating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final langCode = Localizations.localeOf(context).languageCode;
    final program = widget.program;

    final plan = widget.programService.buildPlan(
      program: program,
      catalog: widget.catalog,
      bodyProfile: widget.userProfile,
      applyJointSafeAdaptations: _adaptLowImpact,
      languageCode: langCode,
    );

    final swappedIdsByDay = <int, Set<String>>{};
    for (final sub in plan.substitutions) {
      swappedIdsByDay
          .putIfAbsent(sub.dayIndex, () => <String>{})
          .add(sub.replacement.id);
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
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
                            program.localizedName(langCode),
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            program.localizedSubtitle(langCode),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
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
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StatusPill(
                          label: program.difficulty.localizedLabel(l10n),
                          color: ExerciseVisualHelpers.colorForDifficulty(
                            program.difficulty,
                            colors,
                          ),
                        ),
                        StatusPill(
                          label: l10n.presetProgramWeeksBadge(
                            program.durationWeeks,
                          ),
                          color: colorScheme.primary,
                        ),
                        StatusPill(
                          label: l10n.presetProgramDaysBadge(
                            program.daysPerWeek,
                          ),
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: program.targetRirRange,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        if (program.includeDeloadWeek)
                          StatusPill(
                            label: l10n.presetProgramDeloadBadge,
                            color: colors.readinessYellow,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.trending_up_rounded,
                                color: colorScheme.primary,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.presetProgramProgressionTitle,
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            program.localizedProgressionSummary(langCode),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_highImpactCount > 0) ...<Widget>[
                      const SizedBox(height: 12),
                      SectionCard(
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                        borderColor: _adaptLowImpact
                            ? colors.readinessGreen.withValues(alpha: 0.55)
                            : colors.cardBorder,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        l10n.presetProgramJointSafeToggleTitle,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.userProfile.shouldProtectJoints
                                            ? l10n.presetProgramJointSafeToggleSubProfile(
                                                _highImpactCount,
                                              )
                                            : l10n.presetProgramJointSafeToggleSubDefault(
                                                _highImpactCount,
                                              ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Switch(
                                  value: _adaptLowImpact,
                                  onChanged: (value) {
                                    setState(() => _adaptLowImpact = value);
                                  },
                                ),
                              ],
                            ),
                            if (plan.hasSubstitutions) ...<Widget>[
                              const Divider(height: 12),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  l10n.presetProgramSwapsAppliedTitle(
                                    plan.substitutions.length,
                                  ),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.readinessGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              for (final sub in plan.substitutions)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '${sub.dayName}: '
                                        '${sub.original.localizedName(langCode)} '
                                        '→ ${sub.replacement.localizedName(langCode)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        sub.reasonSummary,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SectionHeader(
                      title: l10n.presetProgramDaysHeader(program.days.length),
                    ),
                    const SizedBox(height: 10),
                    for (
                      var dayIdx = 0;
                      dayIdx < plan.routine.days.length;
                      dayIdx++
                    ) ...<Widget>[
                      if (dayIdx > 0) const SizedBox(height: 12),
                      _ProgramDayPreviewCard(
                        daySpec: program.days[dayIdx],
                        routineDay: plan.routine.days[dayIdx],
                        swappedIds:
                            swappedIdsByDay[program.days[dayIdx].dayIndex] ??
                            const <String>{},
                        langCode: langCode,
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _activating ? null : () => _activate(plan),
                      icon: _activating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.rocket_launch_rounded, size: 19),
                      label: Text(
                        _activating
                            ? l10n.presetProgramActivatingBtn
                            : l10n.presetProgramActivateBtn,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProgramDayPreviewCard extends StatelessWidget {
  const _ProgramDayPreviewCard({
    required this.daySpec,
    required this.routineDay,
    required this.swappedIds,
    required this.langCode,
  });

  final PresetProgramDay daySpec;
  final RoutineDay routineDay;
  final Set<String> swappedIds;
  final String langCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  routineDay.dayName,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              StatusPill(
                label: '${routineDay.totalSets} sets',
                color: colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            daySpec.localizedFocus(langCode),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const Divider(height: 18),
          for (var i = 0; i < routineDay.exercises.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final item = routineDay.exercises[i];
                final spec = daySpec.exercises[i];
                final exercise = item.exercise;
                final isSwapped = swappedIds.contains(item.exerciseId);
                final displayName =
                    exercise?.localizedName(langCode) ?? item.displayName;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                displayName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (isSwapped)
                                StatusPill(
                                  label: l10n.presetProgramSwappedChip,
                                  color: colors.readinessGreen,
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.presetProgramSetsRepsMeta(
                              spec.targetSets,
                              spec.targetRepsLabel,
                              spec.targetRir,
                              spec.restSeconds,
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (exercise != null)
                      IconButton(
                        tooltip: l10n.detailEyebrow,
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            ExerciseDetailSheet.show(context, exercise),
                        icon: const Icon(Icons.info_outline_rounded, size: 19),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
