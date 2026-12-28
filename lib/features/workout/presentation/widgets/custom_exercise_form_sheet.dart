import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/exercise.dart';

/// Formulario compacto para crear o editar un ejercicio personalizado (`isCustom = true`).
class CustomExerciseFormSheet extends StatefulWidget {
  const CustomExerciseFormSheet({
    super.key,
    this.initialExercise,
  });

  final Exercise? initialExercise;

  static Future<Exercise?> show(
    BuildContext context, {
    Exercise? initialExercise,
  }) {
    return showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomExerciseFormSheet(initialExercise: initialExercise),
    );
  }

  @override
  State<CustomExerciseFormSheet> createState() =>
      _CustomExerciseFormSheetState();
}

class _CustomExerciseFormSheetState extends State<CustomExerciseFormSheet> {
  late final TextEditingController _nameController;
  late MuscleGroup _primaryMuscle;
  late Set<MuscleGroup> _secondaryMuscles;
  late EquipmentType _equipment;
  late ExerciseEnvironment _environment;
  late ImpactLevel _impactLevel;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialExercise;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _primaryMuscle = initial?.primaryMuscle ?? MuscleGroup.chest;
    _secondaryMuscles = <MuscleGroup>{
      if (initial != null)
        for (final raw in initial.secondaryMuscles)
          ...MuscleGroup.values.where(
            (m) => m.dbValue == raw || m.label == raw,
          ),
    }..remove(_primaryMuscle);
    _equipment = initial?.equipment ?? EquipmentType.dumbbells;
    _environment = initial?.environment ?? ExerciseEnvironment.gym;
    _impactLevel = initial?.impactLevel ?? ImpactLevel.low;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  MovementPattern _inferMovementPattern() {
    return switch (_primaryMuscle) {
      MuscleGroup.chest => MovementPattern.horizontalPush,
      MuscleGroup.back => MovementPattern.horizontalPull,
      MuscleGroup.shoulders => MovementPattern.verticalPush,
      MuscleGroup.quads => MovementPattern.kneeDominant,
      MuscleGroup.hamstringsGlutes => MovementPattern.hipHinge,
      MuscleGroup.core => MovementPattern.core,
      MuscleGroup.biceps || MuscleGroup.triceps => MovementPattern.isolation,
    };
  }

  void _save() {
    final l10n = context.l10n;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = l10n.customExerciseNameRequired);
      return;
    }

    final initial = widget.initialExercise;
    final slug = trimmedName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id =
        initial?.id ??
        'custom_${slug.isEmpty ? 'exercise' : slug}_${DateTime.now().millisecondsSinceEpoch}';

    final fatigue = switch (_impactLevel) {
      ImpactLevel.high => FatigueLevel.high,
      ImpactLevel.medium => FatigueLevel.medium,
      ImpactLevel.low => FatigueLevel.low,
    };

    final jointFriendly = <String>[
      if (_impactLevel == ImpactLevel.low) JointFriendlyTags.kneeFriendly,
      if (_impactLevel == ImpactLevel.low) JointFriendlyTags.lowBackSafe,
    ];
    final jointLoad = <String>[
      if (_impactLevel == ImpactLevel.high &&
          (_primaryMuscle == MuscleGroup.quads ||
              _primaryMuscle == MuscleGroup.hamstringsGlutes))
        JointLoadTags.knees,
    ];

    final result = Exercise(
      id: id,
      name: trimmedName,
      description:
          initial?.description.isNotEmpty == true
              ? initial!.description
              : '${_primaryMuscle.label} · ${_equipment.label} · ${_environment.label}',
      primaryMuscle: _primaryMuscle,
      secondaryMuscles: _secondaryMuscles
          .where((m) => m != _primaryMuscle)
          .map((m) => m.label)
          .toList(growable: false),
      movementPattern: initial?.movementPattern ?? _inferMovementPattern(),
      equipment: _equipment,
      fatigueLevel: fatigue,
      jointFriendlyTags: jointFriendly,
      postureCues:
          initial?.postureCues.isNotEmpty == true
              ? initial!.postureCues
              : const <String>[
                  'Mantén el tronco estable y controla el tempo en todo el recorrido.',
                  'Evita compensaciones bruscas y respira de forma controlada.',
                ],
      commonMistake:
          initial?.commonMistake.isNotEmpty == true
              ? initial!.commonMistake
              : 'Usar demasiado impulso perdiendo control técnico.',
      impactLevel: _impactLevel,
      jointLoadTags: jointLoad,
      environment: _environment,
      nameEn: trimmedName,
      descriptionEn:
          '${_primaryMuscle.dbValue} · ${_equipment.dbValue} · ${_environment.dbValue}',
      isCustom: true,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: colors.cardBorder),
            left: BorderSide(color: colors.cardBorder),
            right: BorderSide(color: colors.cardBorder),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.initialExercise == null
                          ? l10n.customExerciseCreateTitle
                          : l10n.customExerciseEditTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: l10n.customExerciseNameLabel,
                  errorText: _nameError,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.customExercisePrimaryMuscle,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: MuscleGroup.values
                    .map(
                      (muscle) => ChoiceChip(
                        label: Text(muscle.localizedLabel(l10n)),
                        selected: _primaryMuscle == muscle,
                        onSelected: (_) {
                          setState(() {
                            _primaryMuscle = muscle;
                            _secondaryMuscles.remove(muscle);
                          });
                        },
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.customExerciseSecondaryMuscles,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: MuscleGroup.values
                    .where((m) => m != _primaryMuscle)
                    .map(
                      (muscle) => FilterChip(
                        label: Text(muscle.localizedLabel(l10n)),
                        selected: _secondaryMuscles.contains(muscle),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _secondaryMuscles.add(muscle);
                            } else {
                              _secondaryMuscles.remove(muscle);
                            }
                          });
                        },
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.customExerciseEquipment,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: EquipmentType.values
                    .map(
                      (equip) => ChoiceChip(
                        label: Text(equip.localizedLabel(l10n)),
                        selected: _equipment == equip,
                        onSelected: (_) => setState(() => _equipment = equip),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.customExerciseEnvironment,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ExerciseEnvironment.values
                    .map(
                      (env) => ChoiceChip(
                        label: Text(env.localizedLabel(l10n)),
                        selected: _environment == env,
                        onSelected: (_) => setState(() => _environment = env),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.customExerciseImpact,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ImpactLevel.values
                    .map(
                      (impact) => ChoiceChip(
                        label: Text(impact.localizedLabel(l10n)),
                        selected: _impactLevel == impact,
                        onSelected: (_) =>
                            setState(() => _impactLevel = impact),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(l10n.commonSave),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
