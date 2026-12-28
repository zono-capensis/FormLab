import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/profile/body_composition_ui_helper.dart';
import '../../../core/profile/user_body_profile.dart';
import '../../../core/profile/user_profile_repository.dart';
import '../../../core/widgets/section_card.dart';
import '../data/exercise_repository.dart';
import '../domain/exercise.dart';
import 'widgets/custom_exercise_form_sheet.dart';
import 'widgets/exercise_card.dart';
import 'widgets/exercise_detail_sheet.dart';

/// Explorador interactivo del Catálogo de Ejercicios con búsqueda y filtros.
class ExerciseCatalogPage extends StatefulWidget {
  const ExerciseCatalogPage({
    super.key,
    this.repository,
    this.userProfileRepository,
    this.initialMuscle,
    this.initialEquipment,
    this.initialEnvironment,
    this.initialLowImpactOnly = false,
  });

  final ExerciseRepository? repository;
  final UserProfileRepository? userProfileRepository;
  final MuscleGroup? initialMuscle;
  final EquipmentType? initialEquipment;
  final ExerciseEnvironment? initialEnvironment;
  final bool initialLowImpactOnly;

  @override
  State<ExerciseCatalogPage> createState() => _ExerciseCatalogPageState();
}

class _ExerciseCatalogPageState extends State<ExerciseCatalogPage> {
  late final ExerciseRepository _repository;
  late final UserProfileRepository _userProfileRepository;
  final TextEditingController _searchController = TextEditingController();

  MuscleGroup? _selectedMuscle;
  EquipmentType? _selectedEquipment;
  ExerciseEnvironment? _selectedEnvironment;
  bool _lowImpactOnly = false;
  UserBodyProfile _userProfile = const UserBodyProfile();
  List<Exercise> _exercises = const <Exercise>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ExerciseRepository();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _selectedMuscle = widget.initialMuscle;
    _selectedEquipment = widget.initialEquipment;
    _selectedEnvironment = widget.initialEnvironment;
    _lowImpactOnly = widget.initialLowImpactOnly;
    _loadProfileAndExercises();
  }

  Future<void> _loadProfileAndExercises() async {
    final profile = await _userProfileRepository.getProfile();
    if (!mounted) {
      return;
    }
    setState(() {
      _userProfile = profile;
      if (!widget.initialLowImpactOnly && profile.shouldProtectJoints) {
        _lowImpactOnly = true;
      }
    });
    await _loadExercises();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _selectedMuscle != null ||
      _selectedEquipment != null ||
      _selectedEnvironment != null ||
      _lowImpactOnly;

  Future<void> _loadExercises() async {
    final results = await _repository.getExercises(
      query: _searchController.text,
      primaryMuscle: _selectedMuscle,
      equipment: _selectedEquipment,
      environment: _selectedEnvironment,
      lowImpactOnly: _lowImpactOnly,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _exercises = results;
      _isLoading = false;
    });
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _selectedMuscle = null;
      _selectedEquipment = null;
      _selectedEnvironment = null;
      _lowImpactOnly = false;
    });
    _loadExercises();
  }

  Future<void> _openCreateOrEditCustomExercise({Exercise? initial}) async {
    final result = await CustomExerciseFormSheet.show(
      context,
      initialExercise: initial,
    );
    if (result == null || !mounted) {
      return;
    }
    await _repository.saveCustomExercise(result);
    await _loadExercises();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.customExerciseSavedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _deleteCustomExercise(Exercise exercise) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.commonDelete),
          content: Text(l10n.customExerciseDeleteConfirm(exercise.name)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonDelete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final deleted = await _repository.deleteCustomExercise(exercise.id);
    if (!mounted) {
      return;
    }
    if (deleted) {
      await _loadExercises();
    }
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            deleted
                ? l10n.customExerciseDeletedMsg
                : l10n.customExerciseDeleteInUseMsg,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workoutCatalogTitle),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => _openCreateOrEditCustomExercise(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l10n.customExerciseCreateBtn),
          ),
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: StatusPill(
                  label: '${_exercises.length}',
                  color: colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadExercises(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.catalogSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: l10n.catalogClearSearchTooltip,
                        onPressed: () {
                          _searchController.clear();
                          _loadExercises();
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: colorScheme.surfaceContainer,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                ),
              ),
            ),
          ),
          _FilterChipRow(
            label: l10n.catalogFilterMuscle,
            chips: <Widget>[
              FilterChip(
                label: Text(l10n.commonAll),
                selected: _selectedMuscle == null,
                onSelected: (_) {
                  if (_selectedMuscle != null) {
                    setState(() => _selectedMuscle = null);
                    _loadExercises();
                  }
                },
              ),
              for (final muscle in MuscleGroup.values)
                FilterChip(
                  label: Text(muscle.localizedLabel(l10n)),
                  selected: _selectedMuscle == muscle,
                  onSelected: (selected) {
                    setState(() {
                      _selectedMuscle = selected ? muscle : null;
                    });
                    _loadExercises();
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
          _FilterChipRow(
            label: l10n.catalogFilterEquipment,
            chips: <Widget>[
              FilterChip(
                label: Text(l10n.commonAll),
                selected: _selectedEquipment == null,
                onSelected: (_) {
                  if (_selectedEquipment != null) {
                    setState(() => _selectedEquipment = null);
                    _loadExercises();
                  }
                },
              ),
              for (final equipment in EquipmentType.values)
                FilterChip(
                  label: Text(equipment.localizedLabel(l10n)),
                  selected: _selectedEquipment == equipment,
                  onSelected: (selected) {
                    setState(() {
                      _selectedEquipment = selected ? equipment : null;
                    });
                    _loadExercises();
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
          _FilterChipRow(
            label: l10n.catalogFilterEnvironment,
            chips: <Widget>[
              FilterChip(
                label: Text(l10n.commonAll),
                selected: _selectedEnvironment == null,
                onSelected: (_) {
                  if (_selectedEnvironment != null) {
                    setState(() => _selectedEnvironment = null);
                    _loadExercises();
                  }
                },
              ),
              for (final env in ExerciseEnvironment.values)
                FilterChip(
                  label: Text(env.localizedLabel(l10n)),
                  selected: _selectedEnvironment == env,
                  onSelected: (selected) {
                    setState(() {
                      _selectedEnvironment = selected ? env : null;
                    });
                    _loadExercises();
                  },
                ),
              FilterChip(
                avatar: const Icon(Icons.health_and_safety_outlined, size: 15),
                label: Text(l10n.impactLow),
                selected: _lowImpactOnly,
                onSelected: (selected) {
                  setState(() => _lowImpactOnly = selected);
                  _loadExercises();
                },
              ),
            ],
          ),
          if (_userProfile.hasCompositionData)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: BodyCompositionBanner(
                profile: _userProfile,
                showDetails: false,
              ),
            ),
          if (_hasActiveFilters)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
              child: Row(
                children: <Widget>[
                  Text(
                    l10n.catalogResultsCount(_exercises.length),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                    label: Text(l10n.catalogClearFilters),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 8),
          const Divider(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _exercises.isEmpty
                    ? _EmptyCatalogState(onClearFilters: _clearFilters)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: _exercises.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final exercise = _exercises[index];
                          final card = ExerciseCard(
                            exercise: exercise,
                            onTap: () =>
                                ExerciseDetailSheet.show(context, exercise),
                          );
                          if (!exercise.isCustom) {
                            return card;
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              card,
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: <Widget>[
                                    StatusPill(
                                      label: l10n.customExerciseBadge,
                                      color: colorScheme.primary,
                                      icon: Icons.star_outline_rounded,
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _openCreateOrEditCustomExercise(
                                            initial: exercise,
                                          ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: Text(l10n.commonEdit),
                                    ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _deleteCustomExercise(exercise),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                      ),
                                      label: Text(l10n.commonDelete),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipRow extends StatelessWidget {
  const _FilterChipRow({
    required this.label,
    required this.chips,
  });

  final String label;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: <Widget>[
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          for (var i = 0; i < chips.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      ),
    );
  }
}

class _EmptyCatalogState extends StatelessWidget {
  const _EmptyCatalogState({required this.onClearFilters});

  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.search_off_rounded,
              size: 44,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.catalogEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.catalogEmptyDesc,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(l10n.catalogShowAll),
            ),
          ],
        ),
      ),
    );
  }
}
