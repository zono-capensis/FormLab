import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/exercise_repository.dart';
import '../../domain/exercise.dart';
import 'custom_exercise_form_sheet.dart';
import 'exercise_card.dart';
import 'exercise_detail_sheet.dart';

/// Selector modal de ejercicios desde el catálogo local (Fase 2).
class ExercisePickerSheet extends StatefulWidget {
  const ExercisePickerSheet({
    super.key,
    this.repository,
    this.excludedExerciseIds = const <String>{},
  });

  final ExerciseRepository? repository;
  final Set<String> excludedExerciseIds;

  static Future<Exercise?> show(
    BuildContext context, {
    ExerciseRepository? repository,
    Set<String> excludedExerciseIds = const <String>{},
  }) {
    return showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExercisePickerSheet(
        repository: repository,
        excludedExerciseIds: excludedExerciseIds,
      ),
    );
  }

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  late final ExerciseRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  MuscleGroup? _selectedMuscle;
  List<Exercise> _exercises = const <Exercise>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ExerciseRepository();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createCustomExercise() async {
    final created = await CustomExerciseFormSheet.show(context);
    if (created == null || !mounted) {
      return;
    }
    await _repository.saveCustomExercise(created);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(created);
  }

  Future<void> _load() async {
    final results = await _repository.getExercises(
      query: _searchController.text,
      primaryMuscle: _selectedMuscle,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _exercises = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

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
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.pickerTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _createCustomExercise,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.customExerciseCreateBtn),
                    ),
                    IconButton(
                      tooltip: l10n.commonClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: l10n.pickerSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: colorScheme.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: <Widget>[
                    FilterChip(
                      label: Text(l10n.commonAll),
                      selected: _selectedMuscle == null,
                      onSelected: (_) {
                        setState(() => _selectedMuscle = null);
                        _load();
                      },
                    ),
                    for (final muscle in MuscleGroup.values) ...<Widget>[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(muscle.localizedLabel(l10n)),
                        selected: _selectedMuscle == muscle,
                        onSelected: (selected) {
                          setState(() {
                            _selectedMuscle = selected ? muscle : null;
                          });
                          _load();
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Divider(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: _exercises.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final exercise = _exercises[index];
                          final alreadyAdded = widget.excludedExerciseIds
                              .contains(exercise.id);

                          return Material(
                            color: colorScheme.surfaceContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: alreadyAdded
                                    ? colorScheme.primary.withValues(alpha: 0.4)
                                    : colors.cardBorder,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              onTap: () => Navigator.of(context).pop(exercise),
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primary.withValues(
                                  alpha: 0.14,
                                ),
                                child: Icon(
                                  ExerciseVisualHelpers.iconForEquipment(
                                    exercise.equipment,
                                  ),
                                  color: colorScheme.primary,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                exercise.name,
                                style: theme.textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                '${exercise.primaryMuscle.localizedLabel(l10n)} · ${exercise.equipment.localizedLabel(l10n)}'
                                '${alreadyAdded ? ' · ${l10n.pickerAlreadyInDay}' : ''}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: alreadyAdded
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: l10n.pickerViewTechniqueTooltip,
                                onPressed: () =>
                                    ExerciseDetailSheet.show(context, exercise),
                                icon: const Icon(Icons.info_outline_rounded),
                              ),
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
