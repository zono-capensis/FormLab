import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/profile/body_composition_ui_helper.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../domain/exercise.dart';
import '../domain/routine.dart';
import '../domain/routine_generator_service.dart';
import 'widgets/routine_exercise_tile.dart';

/// Asistente paso a paso para generar rutinas balanceadas 100% offline.
class RoutineGeneratorPage extends StatefulWidget {
  const RoutineGeneratorPage({
    super.key,
    this.exerciseRepository,
    this.routineRepository,
    this.userProfileRepository,
    this.generatorService = const RoutineGeneratorService(),
  });

  final ExerciseRepository? exerciseRepository;
  final RoutineRepository? routineRepository;
  final UserProfileRepository? userProfileRepository;
  final RoutineGeneratorService generatorService;

  @override
  State<RoutineGeneratorPage> createState() => _RoutineGeneratorPageState();
}

class _RoutineGeneratorPageState extends State<RoutineGeneratorPage> {
  late final ExerciseRepository _exerciseRepository;
  late final RoutineRepository _routineRepository;
  late final UserProfileRepository _userProfileRepository;

  int _daysPerWeek = 4;
  int _estimatedMinutes = 60;
  RoutineGoal _goal = RoutineGoal.recomposition;
  final Set<GeneratorEquipmentOption> _equipment = <GeneratorEquipmentOption>{
    GeneratorEquipmentOption.fullGym,
  };
  ExerciseEnvironment? _environment;
  bool _jointSafeMode = false;
  UserBodyProfile _userProfile = const UserBodyProfile();
  int _variationSeed = 0;

  List<Exercise> _catalog = const <Exercise>[];
  Routine? _previewRoutine;
  int _previewDayIndex = 0;
  final TextEditingController _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _exerciseRepository = widget.exerciseRepository ?? ExerciseRepository();
    _routineRepository = widget.routineRepository ?? RoutineRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _loadCatalog();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    final exercises = await _exerciseRepository.getExercises();
    final profile = await _userProfileRepository.getProfile();
    if (!mounted) {
      return;
    }
    setState(() {
      _catalog = exercises;
      _userProfile = profile;
      _jointSafeMode = profile.shouldProtectJoints;
      if (profile.trainingGoal != null) {
        _goal = profile.trainingGoal!.toRoutineGoal();
      }
    });
  }

  String _splitHint(BuildContext context, int days) {
    final l10n = context.l10n;
    return switch (days) {
      2 || 3 => l10n.generatorSplitFullBody,
      4 => l10n.generatorSplitUpperLower,
      _ => l10n.generatorSplitPpl,
    };
  }

  void _toggleEquipment(GeneratorEquipmentOption option, bool selected) {
    setState(() {
      if (option == GeneratorEquipmentOption.fullGym) {
        if (selected) {
          _equipment
            ..clear()
            ..add(GeneratorEquipmentOption.fullGym);
        } else if (_equipment.length > 1) {
          _equipment.remove(option);
        }
      } else {
        _equipment.remove(GeneratorEquipmentOption.fullGym);
        if (selected) {
          _equipment.add(option);
        } else {
          _equipment.remove(option);
        }
        if (_equipment.isEmpty) {
          _equipment.add(GeneratorEquipmentOption.bodyweight);
        }
      }
    });
  }

  Future<void> _generatePreview({bool nextVariant = false}) async {
    if (_catalog.isEmpty) {
      await _loadCatalog();
    }
    if (!mounted || _catalog.isEmpty) {
      return;
    }
    final seed = nextVariant ? _variationSeed + 1 : 0;
    final generated = widget.generatorService.generate(
      catalog: _catalog,
      config: RoutineGeneratorConfig(
        daysPerWeek: _daysPerWeek,
        estimatedMinutes: _estimatedMinutes,
        goal: _goal,
        equipmentOptions: Set<GeneratorEquipmentOption>.from(_equipment),
        environment: _environment,
        jointSafeMode: _jointSafeMode,
        recommendationStrategy: _userProfile.hasCompositionData
            ? _userProfile.compositionAssessment.strategy
            : null,
        variationSeed: seed,
      ),
    );
    setState(() {
      _variationSeed = seed;
      _previewRoutine = generated;
      _previewDayIndex = 0;
      _nameController.text = generated.name;
    });
  }

  Future<void> _savePreview() async {
    final preview = _previewRoutine;
    if (preview == null || _isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    final finalName = _nameController.text.trim().isEmpty
        ? preview.name
        : _nameController.text.trim();

    await _routineRepository.saveRoutine(
      preview.copyWith(name: finalName),
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPreviewStep = _previewRoutine != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPreviewStep
              ? l10n.generatorTitlePreview
              : l10n.generatorTitleConfig,
        ),
        leading: isPreviewStep
            ? IconButton(
                tooltip: l10n.generatorBackTooltip,
                onPressed: () => setState(() => _previewRoutine = null),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
      ),
      body: isPreviewStep
          ? _buildPreviewStep(context)
          : _buildConfigStep(context),
    );
  }

  Widget _buildConfigStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        StatusPill(
          label: l10n.generatorStep1Badge,
          color: colorScheme.primary,
          icon: Icons.auto_awesome_outlined,
        ),
        if (_userProfile.hasCompositionData) ...<Widget>[
          const SizedBox(height: 12),
          BodyCompositionBanner(profile: _userProfile),
        ],
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.generatorDaysQuestion,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _splitHint(context, _daysPerWeek),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RoutineGeneratorService.supportedDays
                    .map(
                      (days) => ChoiceChip(
                        label: Text(l10n.commonDaysCount(days)),
                        selected: _daysPerWeek == days,
                        onSelected: (_) => setState(() => _daysPerWeek = days),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.generatorTimeTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.generatorTimeDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RoutineGeneratorService.supportedMinutes
                    .map(
                      (minutes) => ChoiceChip(
                        label: Text(l10n.commonMinCount(minutes)),
                        selected: _estimatedMinutes == minutes,
                        onSelected: (_) =>
                            setState(() => _estimatedMinutes = minutes),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.generatorGoalTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.generatorGoalDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RoutineGoal.values
                    .map(
                      (goal) => ChoiceChip(
                        label: Text(goal.localizedLabel(l10n)),
                        selected: _goal == goal,
                        onSelected: (_) => setState(() => _goal = goal),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.generatorEquipmentTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.generatorEquipmentDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GeneratorEquipmentOption.values
                    .map(
                      (option) => FilterChip(
                        label: Text(option.localizedLabel(l10n)),
                        selected: _equipment.contains(option),
                        onSelected: (selected) =>
                            _toggleEquipment(option, selected),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.generatorEnvironmentTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.generatorEnvironmentDesc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text(l10n.commonAll),
                    selected: _environment == null,
                    onSelected: (_) => setState(() => _environment = null),
                  ),
                  for (final env in ExerciseEnvironment.values)
                    ChoiceChip(
                      label: Text(env.localizedLabel(l10n)),
                      selected: _environment == env,
                      onSelected: (_) => setState(() => _environment = env),
                    ),
                ],
              ),
            ],
          ),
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
                    Icons.health_and_safety_outlined,
                    color: _jointSafeMode
                        ? theme.extension<FormLabColors>()!.readinessGreen
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.generatorJointSafeTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.generatorJointSafeDesc,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _jointSafeMode,
                    onChanged: (value) =>
                        setState(() => _jointSafeMode = value),
                  ),
                ],
              ),
              if (_userProfile.isHighBmi)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.settingsJointSafeAutoNote,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.extension<FormLabColors>()!.readinessYellow,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _generatePreview,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(l10n.generatorPreviewBtn),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final routine = _previewRoutine!;
    final currentDay = routine.days[_previewDayIndex];

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: <Widget>[
              StatusPill(
                label: l10n.generatorStep2Badge,
                color: colorScheme.primary,
                icon: Icons.check_circle_outline_rounded,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.workoutRoutineNameLabel,
                  filled: true,
                  fillColor: colorScheme.surfaceContainer,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        StatusPill(
                          label: l10n.commonDaysCount(routine.daysPerWeek),
                          color: colorScheme.primary,
                        ),
                        StatusPill(
                          label: l10n.commonApproxMin(routine.estimatedMinutes),
                          color: colorScheme.secondary,
                        ),
                        StatusPill(
                          label: routine.goal.localizedLabel(l10n),
                          color: colorScheme.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      routine.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: routine.days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final day = routine.days[index];
                    return ChoiceChip(
                      label: Text(
                        l10n.routineDetailDayLabel(day.dayIndex, day.dayName),
                      ),
                      selected: index == _previewDayIndex,
                      onSelected: (_) =>
                          setState(() => _previewDayIndex = index),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Text(
                    currentDay.dayName,
                    style: theme.textTheme.titleMedium,
                  ),
                  const Spacer(),
                  Text(
                    l10n.routineDetailDayMeta(
                      currentDay.exercises.length,
                      currentDay.totalSets,
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < currentDay.exercises.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 10),
                RoutineExerciseTile(
                  item: currentDay.exercises[i],
                  index: i,
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _generatePreview(nextVariant: true),
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(l10n.generatorVariantBtn),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _savePreview,
                    icon: const Icon(Icons.bookmark_added_outlined, size: 18),
                    label: Text(l10n.generatorSaveBtn),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
