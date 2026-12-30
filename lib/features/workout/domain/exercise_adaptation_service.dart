import '../../../core/profile/body_composition_classifier.dart';
import 'exercise.dart';

/// Motivos soportados para buscar reemplazos dinámicos 100% offline.
enum SwapReason {
  equipmentUnavailable(
    label: 'Sin equipo',
    description: 'Equipo ocupado o no disponible',
  ),
  lowerFatigue(
    label: 'Menor fatiga',
    description: 'Fatiga acumulada o baja energía hoy',
  ),
  lowBackSafe(
    label: 'Cuidar espalda',
    description: 'Alternativas amigables con zona lumbar',
    jointTag: JointFriendlyTags.lowBackSafe,
  ),
  wristFriendly(
    label: 'Cuidar muñecas',
    description: 'Menor estrés articular en muñecas',
    jointTag: JointFriendlyTags.wristFriendly,
  ),
  kneeFriendly(
    label: 'Cuidar rodillas',
    description: 'Menor carga o impacto sobre rodillas',
    jointTag: JointFriendlyTags.kneeFriendly,
  );

  const SwapReason({
    required this.label,
    required this.description,
    this.jointTag,
  });

  final String label;
  final String description;
  final String? jointTag;
}

/// Alternativa recomendada por el motor offline de reemplazo.
class SwapSuggestion {
  const SwapSuggestion({
    required this.exercise,
    required this.reasonSummary,
    required this.matchScore,
  });

  final Exercise exercise;
  final String reasonSummary;
  final int matchScore;
}

/// Ejercicio complementario sugerido para equilibrar una sesión o día de rutina.
class ComplementarySuggestion {
  const ComplementarySuggestion({
    required this.exercise,
    required this.rationale,
  });

  final Exercise exercise;
  final String rationale;
}

/// Motor puro en Dart (100% offline) para reemplazos en vivo y complementarios.
class ExerciseAdaptationService {
  const ExerciseAdaptationService();

  /// Busca alternativas compatibles para [current] en [catalog] según [reason].
  ///
  /// Prioriza siempre la coincidencia de `primaryMuscle` + `movementPattern`
  /// antes de relajar criterios para asegurar opciones útiles en el gimnasio.
  /// Cuando [jointSafeMode] está activo (IMC ≥ 30 o modo bajo impacto), prioriza
  /// ejercicios de impacto bajo y penaliza alta presión en rodillas.
  List<SwapSuggestion> findSwapAlternatives({
    required Exercise current,
    required List<Exercise> catalog,
    required SwapReason reason,
    Set<String> excludeExerciseIds = const <String>{},
    bool jointSafeMode = false,
    ExerciseRecommendationStrategy? recommendationStrategy,
    int limit = 6,
  }) {
    final effectiveJointSafe =
        jointSafeMode ||
        recommendationStrategy ==
            ExerciseRecommendationStrategy.lowImpactJointSafe;
    final effectiveStrategy =
        recommendationStrategy ??
        (effectiveJointSafe
            ? ExerciseRecommendationStrategy.lowImpactJointSafe
            : ExerciseRecommendationStrategy.standard);
    final excluded = <String>{...excludeExerciseIds, current.id};
    final candidates = catalog
        .where((e) => !excluded.contains(e.id))
        .toList(growable: false);

    final filtered = _filterByReason(
      current: current,
      candidates: candidates,
      reason: reason,
    );

    final scored =
        filtered
            .map(
              (candidate) => _scoreCandidate(
                current: current,
                candidate: candidate,
                reason: reason,
                jointSafeMode: effectiveJointSafe,
                strategy: effectiveStrategy,
              ),
            )
            .toList()
          ..sort((a, b) {
            final scoreDiff = b.matchScore.compareTo(a.matchScore);
            if (scoreDiff != 0) {
              return scoreDiff;
            }
            return a.exercise.name.compareTo(b.exercise.name);
          });

    return scored.take(limit).toList(growable: false);
  }

  /// Indica si conviene advertir al usuario en modo de protección articular.
  bool shouldWarnJointImpact(
    Exercise exercise, {
    required bool jointSafeMode,
    ExerciseRecommendationStrategy? recommendationStrategy,
  }) {
    final effectiveJointSafe =
        jointSafeMode ||
        recommendationStrategy ==
            ExerciseRecommendationStrategy.lowImpactJointSafe;
    return effectiveJointSafe &&
        (exercise.hasHighKneeLoad || exercise.impactLevel == ImpactLevel.high);
  }

  /// Analiza los ejercicios trabajados y sugiere 1 o 2 complementarios ausentes
  /// para equilibrar postura, estabilidad central o cadena posterior.
  List<ComplementarySuggestion> suggestComplementaryExercises({
    required List<Exercise> workedExercises,
    required List<Exercise> catalog,
    int maxSuggestions = 2,
  }) {
    if (workedExercises.isEmpty || catalog.isEmpty) {
      return const <ComplementarySuggestion>[];
    }

    final workedIds = workedExercises.map((e) => e.id).toSet();
    final workedMuscles = workedExercises.map((e) => e.primaryMuscle).toSet();
    final workedPatterns = workedExercises
        .map((e) => e.movementPattern)
        .toSet();

    final suggestions = <ComplementarySuggestion>[];
    final pickedIds = <String>{...workedIds};

    void tryAddCandidate({
      required List<String> preferredIds,
      required bool Function(Exercise e) predicate,
      required String rationale,
    }) {
      if (suggestions.length >= maxSuggestions) {
        return;
      }
      Exercise? match;
      for (final id in preferredIds) {
        for (final item in catalog) {
          if (item.id == id && !pickedIds.contains(item.id)) {
            match = item;
            break;
          }
        }
        if (match != null) {
          break;
        }
      }
      match ??= _firstWhereOrNull(
        catalog,
        (e) => !pickedIds.contains(e.id) && predicate(e),
      );
      if (match != null) {
        pickedIds.add(match.id);
        suggestions.add(
          ComplementarySuggestion(exercise: match, rationale: rationale),
        );
      }
    }

    final hasPush =
        workedPatterns.contains(MovementPattern.horizontalPush) ||
        workedPatterns.contains(MovementPattern.verticalPush) ||
        workedMuscles.contains(MuscleGroup.chest);
    final hasRearDeltBalance =
        workedIds.contains('cable_face_pull') ||
        workedIds.contains('band_pull_apart');
    final hasCore =
        workedPatterns.contains(MovementPattern.core) ||
        workedMuscles.contains(MuscleGroup.core);
    final hasQuads =
        workedMuscles.contains(MuscleGroup.quads) ||
        workedPatterns.contains(MovementPattern.kneeDominant);
    final hasPosteriorChain =
        workedMuscles.contains(MuscleGroup.hamstringsGlutes) ||
        workedPatterns.contains(MovementPattern.hipHinge);
    final hasPull =
        workedPatterns.contains(MovementPattern.horizontalPull) ||
        workedPatterns.contains(MovementPattern.verticalPull) ||
        workedMuscles.contains(MuscleGroup.back);

    // 1. Empuje sin balance escapular / deltoide posterior.
    if (hasPush && !hasRearDeltBalance) {
      tryAddCandidate(
        preferredIds: const <String>['cable_face_pull', 'band_pull_apart'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.shoulders &&
            e.movementPattern == MovementPattern.horizontalPull,
        rationale: 'Equilibra el trabajo de empuje fortaleciendo deltoide posterior y manguito rotador.',
      );
    }

    // 2. Cuádriceps sin compensación de cadena posterior / glúteo.
    if (hasQuads && !hasPosteriorChain) {
      tryAddCandidate(
        preferredIds: const <String>['banded_glute_bridge', 'lying_leg_curl'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.hamstringsGlutes &&
            e.fatigueLevel == FatigueLevel.low,
        rationale: 'Compensa la cadena posterior con baja fatiga lumbar tras trabajo dominante de rodilla.',
      );
    }

    // 3. Sesión sin trabajo de estabilización de core.
    if (!hasCore) {
      tryAddCandidate(
        preferredIds: const <String>['cable_pallof_press', 'forearm_plank'],
        predicate: (e) => e.movementPattern == MovementPattern.core,
        rationale: 'Añade estabilidad central anti-rotación / anti-extensión con baja fatiga.',
      );
    }

    // 4. Jalón sin empuje ligero o salud escapular.
    if (hasPull && !hasRearDeltBalance) {
      tryAddCandidate(
        preferredIds: const <String>['band_pull_apart', 'cable_face_pull'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.shoulders &&
            e.fatigueLevel == FatigueLevel.low,
        rationale: 'Refuerza control escapular y postura torácica al cerrar tu bloque de espalda.',
      );
    }

    // 5. Fallback equilibrado de baja fatiga si aún falta completar 1-2 sugerencias.
    if (suggestions.isEmpty) {
      tryAddCandidate(
        preferredIds: const <String>[
          'band_pull_apart',
          'forearm_plank',
          'banded_glute_bridge',
        ],
        predicate: (e) => e.fatigueLevel == FatigueLevel.low,
        rationale: 'Complemento ligero de baja fatiga para cerrar la sesión con buen balance articular.',
      );
    }

    return List<ComplementarySuggestion>.unmodifiable(suggestions);
  }

  List<Exercise> _filterByReason({
    required Exercise current,
    required List<Exercise> candidates,
    required SwapReason reason,
  }) {
    switch (reason) {
      case SwapReason.equipmentUnavailable:
        final differentEquipment = candidates
            .where((e) => e.equipment != current.equipment)
            .toList(growable: false);
        final sameMuscle = differentEquipment
            .where((e) => e.primaryMuscle == current.primaryMuscle)
            .toList(growable: false);
        if (sameMuscle.isNotEmpty) {
          return sameMuscle;
        }
        final samePattern = differentEquipment
            .where((e) => e.movementPattern == current.movementPattern)
            .toList(growable: false);
        return samePattern.isNotEmpty ? samePattern : differentEquipment;

      case SwapReason.lowerFatigue:
        final currentRank = _fatigueRank(current.fatigueLevel);
        final lowerSameMuscle = candidates
            .where((e) {
              if (e.primaryMuscle != current.primaryMuscle) {
                return false;
              }
              final rank = _fatigueRank(e.fatigueLevel);
              return currentRank > 0 ? rank < currentRank : rank == 0;
            })
            .toList(growable: false);
        if (lowerSameMuscle.isNotEmpty) {
          return lowerSameMuscle;
        }
        final lowOrEqualSameMuscle = candidates
            .where(
              (e) =>
                  e.primaryMuscle == current.primaryMuscle &&
                  _fatigueRank(e.fatigueLevel) <= currentRank,
            )
            .toList(growable: false);
        if (lowOrEqualSameMuscle.isNotEmpty) {
          return lowOrEqualSameMuscle;
        }
        return candidates
            .where((e) => e.fatigueLevel == FatigueLevel.low)
            .toList(growable: false);

      case SwapReason.lowBackSafe:
      case SwapReason.wristFriendly:
      case SwapReason.kneeFriendly:
        final tag = reason.jointTag!;
        final taggedSameMuscle = candidates
            .where(
              (e) =>
                  e.primaryMuscle == current.primaryMuscle &&
                  e.jointFriendlyTags.contains(tag),
            )
            .toList(growable: false);
        if (taggedSameMuscle.isNotEmpty) {
          return taggedSameMuscle;
        }
        final taggedSamePattern = candidates
            .where(
              (e) =>
                  e.movementPattern == current.movementPattern &&
                  e.jointFriendlyTags.contains(tag),
            )
            .toList(growable: false);
        if (taggedSamePattern.isNotEmpty) {
          return taggedSamePattern;
        }
        return candidates
            .where((e) => e.jointFriendlyTags.contains(tag))
            .toList(growable: false);
    }
  }

  SwapSuggestion _scoreCandidate({
    required Exercise current,
    required Exercise candidate,
    required SwapReason reason,
    required bool jointSafeMode,
    required ExerciseRecommendationStrategy strategy,
  }) {
    var score = 0;
    final sameMuscle = candidate.primaryMuscle == current.primaryMuscle;
    final samePattern = candidate.movementPattern == current.movementPattern;

    if (sameMuscle && samePattern) {
      score += 100;
    } else if (sameMuscle) {
      score += 55;
    } else if (samePattern) {
      score += 35;
    }

    if (candidate.equipment != current.equipment) {
      score += reason == SwapReason.equipmentUnavailable ? 25 : 5;
    }

    final fatigueDelta =
        _fatigueRank(current.fatigueLevel) -
        _fatigueRank(candidate.fatigueLevel);
    if (reason == SwapReason.lowerFatigue) {
      score += fatigueDelta * 20;
      if (candidate.fatigueLevel == FatigueLevel.low) {
        score += 10;
      }
    }

    final jointTag = reason.jointTag;
    if (jointTag != null && candidate.jointFriendlyTags.contains(jointTag)) {
      score += 30;
    }

    if (jointSafeMode) {
      score += switch (candidate.impactLevel) {
        ImpactLevel.low => 40,
        ImpactLevel.medium => 5,
        ImpactLevel.high => -55,
      };
      if (candidate.hasHighKneeLoad) {
        score -= 35;
      }
      if (candidate.jointFriendlyTags.contains(
        JointFriendlyTags.kneeFriendly,
      )) {
        score += 15;
      }
      if (candidate.equipment == EquipmentType.machine ||
          candidate.equipment == EquipmentType.cable) {
        score += 10;
      }
      if (candidate.environment == ExerciseEnvironment.pool) {
        score += 10;
      }
    } else if (strategy ==
        ExerciseRecommendationStrategy.hypertrophyHeavyCompounds) {
      if (candidate.equipment == EquipmentType.barbell ||
          candidate.equipment == EquipmentType.dumbbells) {
        score += 12;
      }
      if (candidate.fatigueLevel == FatigueLevel.medium ||
          candidate.fatigueLevel == FatigueLevel.high) {
        score += 8;
      }
    } else if (strategy ==
        ExerciseRecommendationStrategy.recompositionControlled) {
      if (candidate.fatigueLevel != FatigueLevel.high) {
        score += 8;
      }
      if (candidate.equipment == EquipmentType.cable ||
          candidate.equipment == EquipmentType.machine ||
          candidate.equipment == EquipmentType.dumbbells) {
        score += 6;
      }
    }

    final summary = _buildReasonSummary(
      current: current,
      candidate: candidate,
      reason: reason,
      sameMuscle: sameMuscle,
      samePattern: samePattern,
      jointSafeMode: jointSafeMode,
    );

    return SwapSuggestion(
      exercise: candidate,
      reasonSummary: summary,
      matchScore: score,
    );
  }

  String _buildReasonSummary({
    required Exercise current,
    required Exercise candidate,
    required SwapReason reason,
    required bool sameMuscle,
    required bool samePattern,
    required bool jointSafeMode,
  }) {
    final base = sameMuscle && samePattern
        ? 'Mismo patrón (${candidate.movementPattern.label})'
        : sameMuscle
        ? 'Mismo grupo (${candidate.primaryMuscle.label})'
        : 'Patrón compatible (${candidate.movementPattern.label})';

    final tail = switch (reason) {
      SwapReason.equipmentUnavailable =>
        '$base · cambia a ${candidate.equipment.label}',
      SwapReason.lowerFatigue =>
        '$base · fatiga ${candidate.fatigueLevel.label.toLowerCase()}',
      SwapReason.lowBackSafe ||
      SwapReason.wristFriendly ||
      SwapReason.kneeFriendly =>
        '$base · ${JointFriendlyTags.labelFor(reason.jointTag!)}',
    };

    if (jointSafeMode && candidate.impactLevel == ImpactLevel.low) {
      return '$tail · bajo impacto';
    }
    return tail;
  }

  int _fatigueRank(FatigueLevel level) {
    return switch (level) {
      FatigueLevel.low => 0,
      FatigueLevel.medium => 1,
      FatigueLevel.high => 2,
    };
  }

  Exercise? _firstWhereOrNull(
    List<Exercise> items,
    bool Function(Exercise e) test,
  ) {
    for (final item in items) {
      if (test(item)) {
        return item;
      }
    }
    return null;
  }
}
