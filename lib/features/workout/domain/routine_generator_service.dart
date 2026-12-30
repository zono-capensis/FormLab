import '../../../core/profile/body_composition_classifier.dart';
import 'exercise.dart';
import 'routine.dart';

/// Opciones de equipamiento disponibles para el asistente de generación offline.
enum GeneratorEquipmentOption {
  fullGym('Gimnasio completo'),
  dumbbells('Mancuernas'),
  cables('Poleas'),
  bodyweight('Peso corporal'),
  bands('Bandas'),
  kettlebells('Kettlebell');

  const GeneratorEquipmentOption(this.label);

  final String label;

  Set<EquipmentType> toEquipmentTypes() {
    return switch (this) {
      GeneratorEquipmentOption.fullGym => EquipmentType.values.toSet(),
      GeneratorEquipmentOption.dumbbells => <EquipmentType>{
        EquipmentType.dumbbells,
      },
      GeneratorEquipmentOption.cables => <EquipmentType>{EquipmentType.cable},
      GeneratorEquipmentOption.bodyweight => <EquipmentType>{
        EquipmentType.bodyweight,
      },
      GeneratorEquipmentOption.bands => <EquipmentType>{EquipmentType.band},
      GeneratorEquipmentOption.kettlebells => <EquipmentType>{
        EquipmentType.kettlebell,
      },
    };
  }
}

/// Configuración de entrada para el generador automático offline.
class RoutineGeneratorConfig {
  const RoutineGeneratorConfig({
    required this.daysPerWeek,
    required this.estimatedMinutes,
    required this.goal,
    required this.equipmentOptions,
    this.environment,
    this.jointSafeMode = false,
    this.recommendationStrategy,
    this.variationSeed = 0,
  });

  final int daysPerWeek;
  final int estimatedMinutes;
  final RoutineGoal goal;
  final Set<GeneratorEquipmentOption> equipmentOptions;

  /// Entorno opcional (`gym`, `park`, `home`, `pool`). Si es nulo, usa gym/tierra.
  final ExerciseEnvironment? environment;

  /// Prioriza ejercicios de bajo impacto (`ImpactLevel.low`) y evita carga alta en rodillas.
  final bool jointSafeMode;

  /// Estrategia derivada de `BodyCompositionClassifier` (opcional para compatibilidad).
  final ExerciseRecommendationStrategy? recommendationStrategy;

  /// Permite rotar variantes equilibradas dentro del catálogo sin usar red.
  final int variationSeed;

  bool get effectiveJointSafeMode =>
      jointSafeMode ||
      recommendationStrategy ==
          ExerciseRecommendationStrategy.lowImpactJointSafe;

  Set<EquipmentType> resolveAllowedEquipment() {
    if (equipmentOptions.isEmpty) {
      return EquipmentType.values.toSet();
    }
    final resolved = <EquipmentType>{};
    for (final option in equipmentOptions) {
      resolved.addAll(option.toEquipmentTypes());
    }
    return resolved;
  }
}

/// Motor puro en Dart para generar rutinas balanceadas 100% offline.
///
/// Selecciona splits según disponibilidad semanal, ajusta series/ejercicios
/// según tiempo por sesión, adapta repeticiones y descansos al objetivo, y
/// cubre patrones biomecánicos sin repetir ejercicios en el mismo día.
class RoutineGeneratorService {
  const RoutineGeneratorService();

  static const List<int> supportedDays = <int>[2, 3, 4, 5];
  static const List<int> supportedMinutes = <int>[30, 45, 60, 75];

  Routine generate({
    required List<Exercise> catalog,
    required RoutineGeneratorConfig config,
    DateTime? now,
  }) {
    final daysPerWeek = config.daysPerWeek.clamp(2, 5);
    final allowedEquipment = config.resolveAllowedEquipment();

    // Filtra primero por entorno si fue seleccionado (ej. piscina, casa, parque).
    final environmentPool = _filterByEnvironment(catalog, config.environment);
    final workingCatalog = environmentPool.isNotEmpty
        ? environmentPool
        : catalog;

    final equipmentFiltered = config.environment == ExerciseEnvironment.pool
        ? workingCatalog
        : workingCatalog
              .where((e) => allowedEquipment.contains(e.equipment))
              .toList(growable: false);

    final effectiveJointSafe = config.effectiveJointSafeMode;
    final strategy =
        config.recommendationStrategy ??
        (effectiveJointSafe
            ? ExerciseRecommendationStrategy.lowImpactJointSafe
            : ExerciseRecommendationStrategy.standard);

    // En modo protección articular (alto % grasa/sobrepeso o preferencia manual),
    // prioriza ejercicios de bajo impacto, máquinas guiadas, poleas y piscina.
    final basePrimary = equipmentFiltered.isNotEmpty
        ? equipmentFiltered
        : workingCatalog;
    final jointSafePrimary = effectiveJointSafe
        ? basePrimary
              .where(
                (e) => e.impactLevel == ImpactLevel.low && !e.hasHighKneeLoad,
              )
              .toList(growable: false)
        : const <Exercise>[];

    final primaryPool = jointSafePrimary.isNotEmpty
        ? jointSafePrimary
        : basePrimary;
    final secondaryPool = workingCatalog
        .where(
          (e) =>
              (allowedEquipment.contains(e.equipment) ||
                  e.equipment == EquipmentType.bodyweight) &&
              (!effectiveJointSafe || e.impactLevel != ImpactLevel.high),
        )
        .toList(growable: false);

    final exercisesPerDay = _exercisesPerSession(config.estimatedMinutes);
    final templates = _splitTemplates(daysPerWeek);
    final usageCount = <String, int>{};

    final generatedDays = <RoutineDay>[];
    for (var dayIdx = 0; dayIdx < templates.length; dayIdx++) {
      final template = templates[dayIdx];
      final usedToday = <String>{};
      final dayExercises = <RoutineExercise>[];
      final activeSlots = template.slots.take(exercisesPerDay).toList();

      for (var slotIdx = 0; slotIdx < activeSlots.length; slotIdx++) {
        final slot = activeSlots[slotIdx];
        final picked = _pickExerciseForSlot(
          slot: slot,
          primaryPool: primaryPool,
          secondaryPool: secondaryPool,
          fullCatalog: workingCatalog,
          usedToday: usedToday,
          usageCount: usageCount,
          goal: config.goal,
          jointSafeMode: effectiveJointSafe,
          strategy: strategy,
          variationSeed: config.variationSeed + dayIdx * 7 + slotIdx,
        );
        if (picked == null) {
          continue;
        }

        usedToday.add(picked.id);
        usageCount[picked.id] = (usageCount[picked.id] ?? 0) + 1;

        final prescription = _prescriptionFor(
          exercise: picked,
          goal: config.goal,
          estimatedMinutes: config.estimatedMinutes,
          isPrimarySlot: slotIdx < 2,
          strategy: strategy,
        );

        dayExercises.add(
          RoutineExercise(
            dayIndex: dayIdx + 1,
            dayName: template.name,
            exerciseId: picked.id,
            orderIndex: dayExercises.length,
            targetSets: prescription.sets,
            targetReps: prescription.reps,
            restSeconds: prescription.restSeconds,
            exercise: picked,
          ),
        );
      }

      generatedDays.add(
        RoutineDay(
          dayIndex: dayIdx + 1,
          dayName: template.name,
          exercises: List<RoutineExercise>.unmodifiable(dayExercises),
        ),
      );
    }

    final splitLabel = config.environment == ExerciseEnvironment.pool
        ? 'Acuático · ${_splitLabel(daysPerWeek)}'
        : _splitLabel(daysPerWeek);
    final equipmentSummary = config.environment == ExerciseEnvironment.pool
        ? 'piscina (bajo impacto)'
        : _equipmentSummary(config.equipmentOptions);
    final jointNote = effectiveJointSafe
        ? ' Prioriza bajo impacto y cuidado articular.'
        : strategy == ExerciseRecommendationStrategy.hypertrophyHeavyCompounds
        ? ' Enfoque en compuestos pesados y sobrecarga progresiva.'
        : strategy == ExerciseRecommendationStrategy.recompositionControlled
        ? ' Compuestos controlados con descansos moderados (60–90 s).'
        : '';

    return Routine(
      name: '$splitLabel · ${config.goal.label}',
      description:
          'Plan $splitLabel de $daysPerWeek días (~${config.estimatedMinutes} min/sesión) '
          'orientado a ${config.goal.label.toLowerCase()} con $equipmentSummary.$jointNote',
      goal: config.goal,
      daysPerWeek: daysPerWeek,
      estimatedMinutes: config.estimatedMinutes,
      isGenerated: true,
      createdAt: now ?? DateTime.now(),
      days: List<RoutineDay>.unmodifiable(generatedDays),
    );
  }

  List<Exercise> _filterByEnvironment(
    List<Exercise> catalog,
    ExerciseEnvironment? environment,
  ) {
    if (environment == null) {
      // Por defecto excluye piscina salvo que el usuario la elija explícitamente.
      final land = catalog
          .where((e) => e.environment != ExerciseEnvironment.pool)
          .toList(growable: false);
      return land.isNotEmpty ? land : catalog;
    }
    if (environment == ExerciseEnvironment.pool) {
      return catalog
          .where((e) => e.environment == ExerciseEnvironment.pool)
          .toList(growable: false);
    }
    if (environment == ExerciseEnvironment.gym) {
      return catalog
          .where((e) => e.environment != ExerciseEnvironment.pool)
          .toList(growable: false);
    }
    if (environment == ExerciseEnvironment.home) {
      return catalog
          .where(
            (e) =>
                e.environment == ExerciseEnvironment.home ||
                e.equipment == EquipmentType.bodyweight ||
                e.equipment == EquipmentType.dumbbells ||
                e.equipment == EquipmentType.band ||
                e.equipment == EquipmentType.kettlebell,
          )
          .where((e) => e.environment != ExerciseEnvironment.pool)
          .toList(growable: false);
    }
    // Parque: peso corporal y bandas.
    return catalog
        .where(
          (e) =>
              e.environment == ExerciseEnvironment.park ||
              e.equipment == EquipmentType.bodyweight ||
              e.equipment == EquipmentType.band,
        )
        .where((e) => e.environment != ExerciseEnvironment.pool)
        .toList(growable: false);
  }

  int _exercisesPerSession(int minutes) {
    if (minutes <= 30) {
      return 4;
    }
    if (minutes <= 45) {
      return 5;
    }
    if (minutes <= 60) {
      return 6;
    }
    return 7;
  }

  String _splitLabel(int daysPerWeek) {
    return switch (daysPerWeek) {
      2 || 3 => 'Full Body',
      4 => 'Torso / Pierna',
      _ => 'Push / Pull / Legs + Torso / Pierna',
    };
  }

  String _equipmentSummary(Set<GeneratorEquipmentOption> options) {
    if (options.isEmpty || options.contains(GeneratorEquipmentOption.fullGym)) {
      return 'gimnasio completo';
    }
    return options.map((o) => o.label.toLowerCase()).join(', ');
  }

  Exercise? _pickExerciseForSlot({
    required _SlotSpec slot,
    required List<Exercise> primaryPool,
    required List<Exercise> secondaryPool,
    required List<Exercise> fullCatalog,
    required Set<String> usedToday,
    required Map<String, int> usageCount,
    required RoutineGoal goal,
    required bool jointSafeMode,
    required ExerciseRecommendationStrategy strategy,
    required int variationSeed,
  }) {
    final pools = <List<Exercise>>[primaryPool, secondaryPool, fullCatalog];

    // 1. Intenta coincidencia exacta por patrón + músculo preferido.
    for (final pool in pools) {
      final exact = pool
          .where((e) {
            if (usedToday.contains(e.id)) {
              return false;
            }
            final matchesPattern = slot.patterns.contains(e.movementPattern);
            final matchesMuscle =
                slot.muscles.isEmpty || slot.muscles.contains(e.primaryMuscle);
            return matchesPattern && matchesMuscle;
          })
          .toList(growable: false);

      if (exact.isNotEmpty) {
        return _selectBestCandidate(
          exact,
          usageCount: usageCount,
          goal: goal,
          jointSafeMode: jointSafeMode,
          strategy: strategy,
          variationSeed: variationSeed,
        );
      }
    }

    // 2. Fallback por grupo muscular preferido.
    for (final pool in pools) {
      if (slot.muscles.isEmpty) {
        continue;
      }
      final byMuscle = pool
          .where((e) {
            return !usedToday.contains(e.id) &&
                slot.muscles.contains(e.primaryMuscle);
          })
          .toList(growable: false);

      if (byMuscle.isNotEmpty) {
        return _selectBestCandidate(
          byMuscle,
          usageCount: usageCount,
          goal: goal,
          jointSafeMode: jointSafeMode,
          strategy: strategy,
          variationSeed: variationSeed,
        );
      }
    }

    // 3. Fallback por patrón biomecánico.
    for (final pool in pools) {
      final byPattern = pool
          .where((e) {
            return !usedToday.contains(e.id) &&
                slot.patterns.contains(e.movementPattern);
          })
          .toList(growable: false);

      if (byPattern.isNotEmpty) {
        return _selectBestCandidate(
          byPattern,
          usageCount: usageCount,
          goal: goal,
          jointSafeMode: jointSafeMode,
          strategy: strategy,
          variationSeed: variationSeed,
        );
      }
    }

    // 4. Último recurso: cualquier ejercicio aún no usado hoy.
    for (final pool in pools) {
      final remaining = pool
          .where((e) => !usedToday.contains(e.id))
          .toList(growable: false);
      if (remaining.isNotEmpty) {
        return _selectBestCandidate(
          remaining,
          usageCount: usageCount,
          goal: goal,
          jointSafeMode: jointSafeMode,
          strategy: strategy,
          variationSeed: variationSeed,
        );
      }
    }

    return null;
  }

  Exercise _selectBestCandidate(
    List<Exercise> candidates, {
    required Map<String, int> usageCount,
    required RoutineGoal goal,
    required bool jointSafeMode,
    required ExerciseRecommendationStrategy strategy,
    required int variationSeed,
  }) {
    final ranked = List<Exercise>.from(candidates)
      ..sort((a, b) {
        if (jointSafeMode) {
          final safeDiff = _jointSafetyScore(b).compareTo(_jointSafetyScore(a));
          if (safeDiff != 0) {
            return safeDiff;
          }
        }

        // Prioriza variedad entre días (menor uso previo).
        final usageDiff = (usageCount[a.id] ?? 0).compareTo(
          usageCount[b.id] ?? 0,
        );
        if (usageDiff != 0) {
          return usageDiff;
        }

        // Prioriza ejercicios adecuados al objetivo y estrategia de composición corporal.
        final scoreA = _goalAffinityScore(a, goal, strategy);
        final scoreB = _goalAffinityScore(b, goal, strategy);
        if (scoreA != scoreB) {
          return scoreB.compareTo(scoreA);
        }

        return a.id.compareTo(b.id);
      });

    // Agrupa empatados con el menor uso previo (y misma seguridad articular) para rotar.
    final minUsage = usageCount[ranked.first.id] ?? 0;
    final topSafety = jointSafeMode ? _jointSafetyScore(ranked.first) : 0;
    final topTier = ranked
        .where(
          (e) =>
              (usageCount[e.id] ?? 0) == minUsage &&
              (!jointSafeMode || _jointSafetyScore(e) == topSafety),
        )
        .toList(growable: false);
    final index = variationSeed % topTier.length;
    return topTier[index];
  }

  int _jointSafetyScore(Exercise exercise) {
    var score = switch (exercise.impactLevel) {
      ImpactLevel.low => 30,
      ImpactLevel.medium => 10,
      ImpactLevel.high => -30,
    };
    if (exercise.jointFriendlyTags.contains(JointFriendlyTags.kneeFriendly)) {
      score += 15;
    }
    if (exercise.equipment == EquipmentType.machine ||
        exercise.equipment == EquipmentType.cable ||
        exercise.environment == ExerciseEnvironment.pool) {
      score += 8;
    }
    if (exercise.hasHighKneeLoad) {
      score -= 25;
    }
    return score;
  }

  int _goalAffinityScore(
    Exercise exercise,
    RoutineGoal goal,
    ExerciseRecommendationStrategy strategy,
  ) {
    final isCompound =
        exercise.movementPattern != MovementPattern.isolation &&
        exercise.movementPattern != MovementPattern.core;

    var score = switch (goal) {
      RoutineGoal.strength =>
        (isCompound ? 2 : 0) +
            (exercise.fatigueLevel == FatigueLevel.high ? 2 : 0) +
            (exercise.equipment == EquipmentType.barbell ? 1 : 0),
      RoutineGoal.hypertrophy =>
        (exercise.fatigueLevel == FatigueLevel.medium ? 2 : 1) +
            (exercise.equipment == EquipmentType.dumbbells ||
                    exercise.equipment == EquipmentType.cable ||
                    exercise.equipment == EquipmentType.machine
                ? 1
                : 0),
      RoutineGoal.recomposition =>
        (isCompound ? 1 : 0) +
            (exercise.fatigueLevel != FatigueLevel.high ? 1 : 0),
      RoutineGoal.endurance =>
        exercise.fatigueLevel == FatigueLevel.low ? 2 : 1,
    };

    switch (strategy) {
      case ExerciseRecommendationStrategy.hypertrophyHeavyCompounds:
        if (isCompound &&
            (exercise.fatigueLevel == FatigueLevel.high ||
                exercise.fatigueLevel == FatigueLevel.medium)) {
          score += 3;
        }
        if (exercise.equipment == EquipmentType.barbell ||
            exercise.equipment == EquipmentType.dumbbells) {
          score += 2;
        }
      case ExerciseRecommendationStrategy.recompositionControlled:
        if (exercise.fatigueLevel != FatigueLevel.high) {
          score += 2;
        }
        if (exercise.equipment == EquipmentType.cable ||
            exercise.equipment == EquipmentType.machine ||
            exercise.equipment == EquipmentType.dumbbells) {
          score += 1;
        }
      case ExerciseRecommendationStrategy.lowImpactJointSafe:
      case ExerciseRecommendationStrategy.standard:
        break;
    }

    return score;
  }

  _SetPrescription _prescriptionFor({
    required Exercise exercise,
    required RoutineGoal goal,
    required int estimatedMinutes,
    required bool isPrimarySlot,
    required ExerciseRecommendationStrategy strategy,
  }) {
    final isCore = exercise.movementPattern == MovementPattern.core;
    final isIsolation = exercise.movementPattern == MovementPattern.isolation;

    final int baseSets;
    if (estimatedMinutes <= 30) {
      baseSets = isPrimarySlot ? 3 : 2;
    } else if (estimatedMinutes <= 45) {
      baseSets = 3;
    } else if (estimatedMinutes <= 60) {
      baseSets = (isPrimarySlot && !isCore) ? 4 : 3;
    } else {
      baseSets = isCore ? 3 : 4;
    }

    if (isCore) {
      return switch (goal) {
        RoutineGoal.strength => _SetPrescription(
          sets: baseSets,
          reps: '10-12',
          restSeconds: 75,
        ),
        RoutineGoal.hypertrophy => _SetPrescription(
          sets: baseSets,
          reps: '12-15',
          restSeconds: 60,
        ),
        RoutineGoal.recomposition => _SetPrescription(
          sets: baseSets,
          reps: '12-15',
          restSeconds: 60,
        ),
        RoutineGoal.endurance => _SetPrescription(
          sets: baseSets,
          reps: '15-20',
          restSeconds: 30,
        ),
      };
    }

    if (strategy == ExerciseRecommendationStrategy.recompositionControlled) {
      return _SetPrescription(
        sets: baseSets,
        reps: isIsolation ? '12-15' : '8-12',
        restSeconds: isIsolation ? 60 : 75,
      );
    }

    if (strategy == ExerciseRecommendationStrategy.hypertrophyHeavyCompounds &&
        goal == RoutineGoal.hypertrophy) {
      return _SetPrescription(
        sets: baseSets,
        reps: isIsolation ? '10-12' : '6-10',
        restSeconds: isIsolation ? 75 : 120,
      );
    }

    return switch (goal) {
      RoutineGoal.strength => _SetPrescription(
        sets: baseSets,
        reps: isIsolation ? '6-8' : '4-6',
        restSeconds: isIsolation ? 105 : 150,
      ),
      RoutineGoal.hypertrophy => _SetPrescription(
        sets: baseSets,
        reps: isIsolation ? '10-15' : '8-10',
        restSeconds: isIsolation ? 75 : 105,
      ),
      RoutineGoal.recomposition => _SetPrescription(
        sets: baseSets,
        reps: isIsolation ? '12-15' : '8-12',
        restSeconds: isIsolation ? 60 : 90,
      ),
      RoutineGoal.endurance => _SetPrescription(
        sets: baseSets,
        reps: '15-20',
        restSeconds: 45,
      ),
    };
  }

  List<_DayTemplate> _splitTemplates(int daysPerWeek) {
    if (daysPerWeek == 2) {
      return const <_DayTemplate>[
        _DayTemplate(name: 'Full Body A', slots: _fullBodyASlots),
        _DayTemplate(name: 'Full Body B', slots: _fullBodyBSlots),
      ];
    }
    if (daysPerWeek == 3) {
      return const <_DayTemplate>[
        _DayTemplate(name: 'Full Body A', slots: _fullBodyASlots),
        _DayTemplate(name: 'Full Body B', slots: _fullBodyBSlots),
        _DayTemplate(name: 'Full Body C', slots: _fullBodyCSlots),
      ];
    }
    if (daysPerWeek == 4) {
      return const <_DayTemplate>[
        _DayTemplate(name: 'Torso A', slots: _upperASlots),
        _DayTemplate(name: 'Pierna A', slots: _lowerASlots),
        _DayTemplate(name: 'Torso B', slots: _upperBSlots),
        _DayTemplate(name: 'Pierna B', slots: _lowerBSlots),
      ];
    }
    return const <_DayTemplate>[
      _DayTemplate(name: 'Empuje (Push)', slots: _pushSlots),
      _DayTemplate(name: 'Jalón (Pull)', slots: _pullSlots),
      _DayTemplate(name: 'Pierna (Legs)', slots: _lowerASlots),
      _DayTemplate(name: 'Torso (Upper)', slots: _upperASlots),
      _DayTemplate(name: 'Pierna y Core', slots: _lowerBSlots),
    ];
  }

  // ---------------------------------------------------------------------------
  // Plantillas de patrones biomecánicos por tipo de sesión (7 slots ordenados)
  // ---------------------------------------------------------------------------

  static const List<_SlotSpec> _fullBodyASlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.kneeDominant],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.hipHinge],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.shoulders, MuscleGroup.biceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps],
    ),
  ];

  static const List<_SlotSpec> _fullBodyBSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.hipHinge],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPush],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.kneeDominant],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.biceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.horizontalPush,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.chest, MuscleGroup.triceps],
    ),
  ];

  static const List<_SlotSpec> _fullBodyCSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.kneeDominant],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.verticalPull,
        MovementPattern.horizontalPull,
      ],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.hipHinge,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.horizontalPull,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps, MuscleGroup.biceps],
    ),
  ];

  static const List<_SlotSpec> _upperASlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPush],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.biceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.horizontalPull,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
  ];

  static const List<_SlotSpec> _upperBSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPush],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.biceps],
    ),
  ];

  static const List<_SlotSpec> _lowerASlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.kneeDominant],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.hipHinge],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.kneeDominant,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.isolation,
        MovementPattern.hipHinge,
      ],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.quads, MuscleGroup.hamstringsGlutes],
    ),
  ];

  static const List<_SlotSpec> _lowerBSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.hipHinge],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.kneeDominant],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.hipHinge,
        MovementPattern.isolation,
      ],
      muscles: <MuscleGroup>[MuscleGroup.hamstringsGlutes],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.quads],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
  ];

  static const List<_SlotSpec> _pushSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPush],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPush],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.chest],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.triceps],
    ),
  ];

  static const List<_SlotSpec> _pullSlots = <_SlotSpec>[
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.verticalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.horizontalPull],
      muscles: <MuscleGroup>[MuscleGroup.shoulders],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.biceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[
        MovementPattern.horizontalPull,
        MovementPattern.verticalPull,
      ],
      muscles: <MuscleGroup>[MuscleGroup.back],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.isolation],
      muscles: <MuscleGroup>[MuscleGroup.biceps],
    ),
    _SlotSpec(
      patterns: <MovementPattern>[MovementPattern.core],
      muscles: <MuscleGroup>[MuscleGroup.core],
    ),
  ];
}

class _DayTemplate {
  const _DayTemplate({required this.name, required this.slots});

  final String name;
  final List<_SlotSpec> slots;
}

class _SlotSpec {
  const _SlotSpec({required this.patterns, required this.muscles});

  final List<MovementPattern> patterns;
  final List<MuscleGroup> muscles;
}

class _SetPrescription {
  const _SetPrescription({
    required this.sets,
    required this.reps,
    required this.restSeconds,
  });

  final int sets;
  final String reps;
  final int restSeconds;
}
