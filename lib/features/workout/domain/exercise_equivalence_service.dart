import '../../../core/profile/body_composition_classifier.dart';
import '../../../core/profile/user_body_profile.dart';
import 'exercise.dart';
import 'exercise_adaptation_service.dart';

/// Alternativa biomecánica evaluada por [ExerciseEquivalenceService].
class ExerciseEquivalence {
  const ExerciseEquivalence({
    required this.exercise,
    required this.reasonSummary,
    required this.matchScore,
    required this.sameMovementPattern,
    required this.samePrimaryMuscle,
    required this.sameEnvironment,
    required this.isLowImpact,
  });

  final Exercise exercise;
  final String reasonSummary;
  final int matchScore;
  final bool sameMovementPattern;
  final bool samePrimaryMuscle;
  final bool sameEnvironment;
  final bool isLowImpact;

  SwapSuggestion toSwapSuggestion() {
    return SwapSuggestion(
      exercise: exercise,
      reasonSummary: reasonSummary,
      matchScore: matchScore,
    );
  }
}

/// Motor inteligente de equivalencias biomecánicas 100% offline.
///
/// Al sustituir un ejercicio durante una sesión o al editar una rutina:
/// 1. Prioriza ejercicios con el mismo **patrón de movimiento** y **músculo principal**.
/// 2. Filtra según **entorno** (`gym`, `home`, `park`, `pool`), **equipamiento disponible**
///    y **perfil de bajo impacto / composición corporal**.
/// 3. Genera un resumen breve bilingüe (ES/EN) explicando el motivo de cada alternativa.
class ExerciseEquivalenceService {
  const ExerciseEquivalenceService();

  List<ExerciseEquivalence> findEquivalents({
    required Exercise current,
    required List<Exercise> catalog,
    SwapReason reason = SwapReason.equipmentUnavailable,
    Set<String> excludeExerciseIds = const <String>{},
    ExerciseEnvironment? preferredEnvironment,
    bool strictEnvironment = false,
    Set<EquipmentType>? availableEquipment,
    bool jointSafeMode = false,
    ExerciseRecommendationStrategy? recommendationStrategy,
    UserBodyProfile? bodyProfile,
    String languageCode = 'es',
    int limit = 6,
  }) {
    final effectiveJointSafe =
        jointSafeMode ||
        (bodyProfile?.shouldProtectJoints ?? false) ||
        recommendationStrategy ==
            ExerciseRecommendationStrategy.lowImpactJointSafe;
    final effectiveStrategy =
        recommendationStrategy ??
        bodyProfile?.compositionAssessment.strategy ??
        (effectiveJointSafe
            ? ExerciseRecommendationStrategy.lowImpactJointSafe
            : ExerciseRecommendationStrategy.standard);

    final excluded = <String>{...excludeExerciseIds, current.id};
    var candidates = catalog
        .where((e) => !excluded.contains(e.id))
        .toList(growable: false);

    // 1. Filtro de equipamiento disponible (estricto cuando el usuario lo especifica).
    if (availableEquipment != null && availableEquipment.isNotEmpty) {
      candidates = candidates
          .where((e) => availableEquipment.contains(e.equipment))
          .toList(growable: false);
    }

    // 2. Filtro de entorno (estricto cuando se elige un entorno específico).
    if (preferredEnvironment != null && strictEnvironment) {
      candidates = candidates
          .where((e) => e.environment == preferredEnvironment)
          .toList(growable: false);
    }

    if (candidates.isEmpty) {
      return const <ExerciseEquivalence>[];
    }

    // 3. Filtro de bajo impacto / protección articular cuando el perfil lo requiere.
    if (effectiveJointSafe) {
      final lowImpactOnly = candidates
          .where((e) => e.impactLevel == ImpactLevel.low && !e.hasHighKneeLoad)
          .toList(growable: false);
      if (lowImpactOnly.isNotEmpty) {
        final hasRelevantLowImpact = lowImpactOnly.any(
          (e) =>
              e.movementPattern == current.movementPattern ||
              e.primaryMuscle == current.primaryMuscle,
        );
        if (hasRelevantLowImpact) {
          candidates = lowImpactOnly;
        }
      } else {
        final nonHighImpact = candidates
            .where(
              (e) => e.impactLevel != ImpactLevel.high && !e.hasHighKneeLoad,
            )
            .toList(growable: false);
        if (nonHighImpact.isNotEmpty) {
          candidates = nonHighImpact;
        }
      }
    }

    // 4. Filtro por motivo de reemplazo respetando patrón + músculo principal.
    final filtered = _filterByReason(
      current: current,
      candidates: candidates,
      reason: reason,
    );

    final targetEnvironment = preferredEnvironment ?? current.environment;
    final scored =
        filtered
            .map(
              (candidate) => _scoreCandidate(
                current: current,
                candidate: candidate,
                reason: reason,
                targetEnvironment: targetEnvironment,
                preferredEnvironment: preferredEnvironment,
                jointSafeMode: effectiveJointSafe,
                strategy: effectiveStrategy,
                languageCode: languageCode,
              ),
            )
            .toList()
          ..sort((a, b) {
            final scoreDiff = b.matchScore.compareTo(a.matchScore);
            if (scoreDiff != 0) {
              return scoreDiff;
            }
            return a.exercise
                .localizedName(languageCode)
                .compareTo(b.exercise.localizedName(languageCode));
          });

    return scored.take(limit).toList(growable: false);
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
        final pool = differentEquipment.isNotEmpty
            ? differentEquipment
            : candidates;
        final exactMatch = pool
            .where(
              (e) =>
                  e.movementPattern == current.movementPattern &&
                  e.primaryMuscle == current.primaryMuscle,
            )
            .toList(growable: false);
        if (exactMatch.length >= 2) {
          return exactMatch;
        }
        final patternOrMuscle = pool
            .where(
              (e) =>
                  e.movementPattern == current.movementPattern ||
                  e.primaryMuscle == current.primaryMuscle,
            )
            .toList(growable: false);
        return patternOrMuscle.isNotEmpty ? patternOrMuscle : pool;

      case SwapReason.lowerFatigue:
        final currentRank = _fatigueRank(current.fatigueLevel);
        final lowerSamePatternMuscle = candidates
            .where(
              (e) =>
                  e.movementPattern == current.movementPattern &&
                  e.primaryMuscle == current.primaryMuscle &&
                  (currentRank > 0
                      ? _fatigueRank(e.fatigueLevel) < currentRank
                      : _fatigueRank(e.fatigueLevel) == 0),
            )
            .toList(growable: false);
        if (lowerSamePatternMuscle.length >= 2) {
          return lowerSamePatternMuscle;
        }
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
        final lowOrEqual = candidates
            .where(
              (e) =>
                  (e.primaryMuscle == current.primaryMuscle ||
                      e.movementPattern == current.movementPattern) &&
                  _fatigueRank(e.fatigueLevel) <= currentRank,
            )
            .toList(growable: false);
        if (lowOrEqual.isNotEmpty) {
          return lowOrEqual;
        }
        return candidates
            .where((e) => e.fatigueLevel == FatigueLevel.low)
            .toList(growable: false);

      case SwapReason.lowBackSafe:
      case SwapReason.wristFriendly:
      case SwapReason.kneeFriendly:
        final tag = reason.jointTag!;
        final taggedExact = candidates
            .where(
              (e) =>
                  e.movementPattern == current.movementPattern &&
                  e.primaryMuscle == current.primaryMuscle &&
                  e.jointFriendlyTags.contains(tag),
            )
            .toList(growable: false);
        if (taggedExact.length >= 2) {
          return taggedExact;
        }
        final taggedPatternOrMuscle = candidates
            .where(
              (e) =>
                  (e.movementPattern == current.movementPattern ||
                      e.primaryMuscle == current.primaryMuscle) &&
                  e.jointFriendlyTags.contains(tag),
            )
            .toList(growable: false);
        if (taggedPatternOrMuscle.isNotEmpty) {
          return taggedPatternOrMuscle;
        }
        return candidates
            .where((e) => e.jointFriendlyTags.contains(tag))
            .toList(growable: false);
    }
  }

  ExerciseEquivalence _scoreCandidate({
    required Exercise current,
    required Exercise candidate,
    required SwapReason reason,
    required ExerciseEnvironment targetEnvironment,
    required ExerciseEnvironment? preferredEnvironment,
    required bool jointSafeMode,
    required ExerciseRecommendationStrategy strategy,
    required String languageCode,
  }) {
    var score = 0;
    final sameMuscle = candidate.primaryMuscle == current.primaryMuscle;
    final samePattern = candidate.movementPattern == current.movementPattern;
    final sameEnvironment = candidate.environment == targetEnvironment;
    final isLowImpact =
        candidate.impactLevel == ImpactLevel.low && !candidate.hasHighKneeLoad;

    // Prioridad 1: patrón biomecánico + músculo principal.
    if (samePattern && sameMuscle) {
      score += 140;
    } else if (samePattern) {
      score += 75;
    } else if (sameMuscle) {
      score += 55;
    }

    // Prioridad 2: afinidad de entorno.
    if (sameEnvironment) {
      score += preferredEnvironment != null ? 35 : 22;
    }

    // Prioridad 3: cambio efectivo de equipamiento cuando aplica.
    if (candidate.equipment != current.equipment) {
      score += reason == SwapReason.equipmentUnavailable ? 25 : 5;
    }

    // Prioridad 4: fatiga y etiquetas articulares.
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

    // Prioridad 5: perfil de bajo impacto y composición corporal.
    if (jointSafeMode) {
      score += switch (candidate.impactLevel) {
        ImpactLevel.low => 45,
        ImpactLevel.medium => 5,
        ImpactLevel.high => -80,
      };
      if (candidate.hasHighKneeLoad) {
        score -= 50;
      }
      if (candidate.jointFriendlyTags.contains(
        JointFriendlyTags.kneeFriendly,
      )) {
        score += 15;
      }
      if (candidate.equipment == EquipmentType.machine ||
          candidate.equipment == EquipmentType.cable ||
          candidate.environment == ExerciseEnvironment.pool) {
        score += 10;
      }
    } else if (strategy ==
        ExerciseRecommendationStrategy.hypertrophyHeavyCompounds) {
      if (candidate.equipment == EquipmentType.barbell ||
          candidate.equipment == EquipmentType.dumbbells ||
          candidate.equipment == EquipmentType.kettlebell) {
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
          candidate.equipment == EquipmentType.dumbbells ||
          candidate.equipment == EquipmentType.kettlebell) {
        score += 6;
      }
    }

    // Cercanía técnica de dificultad.
    if (candidate.difficulty == current.difficulty) {
      score += 6;
    }

    final summary = _buildReasonSummary(
      candidate: candidate,
      reason: reason,
      sameMuscle: sameMuscle,
      samePattern: samePattern,
      sameEnvironment: sameEnvironment,
      preferredEnvironment: preferredEnvironment,
      jointSafeMode: jointSafeMode,
      isLowImpact: isLowImpact,
      languageCode: languageCode,
    );

    return ExerciseEquivalence(
      exercise: candidate,
      reasonSummary: summary,
      matchScore: score,
      sameMovementPattern: samePattern,
      samePrimaryMuscle: sameMuscle,
      sameEnvironment: sameEnvironment,
      isLowImpact: isLowImpact,
    );
  }

  String _buildReasonSummary({
    required Exercise candidate,
    required SwapReason reason,
    required bool sameMuscle,
    required bool samePattern,
    required bool sameEnvironment,
    required ExerciseEnvironment? preferredEnvironment,
    required bool jointSafeMode,
    required bool isLowImpact,
    required String languageCode,
  }) {
    final isEn = languageCode == 'en';
    final parts = <String>[];

    if (samePattern && sameMuscle) {
      parts.add(isEn ? 'Same pattern' : 'Mismo patrón');
    } else if (samePattern) {
      parts.add(isEn ? 'Same movement pattern' : 'Mismo patrón de movimiento');
    } else {
      parts.add(isEn ? 'Same primary muscle' : 'Mismo músculo principal');
    }

    if (jointSafeMode && isLowImpact) {
      parts.add(isEn ? 'Low joint impact' : 'Bajo impacto articular');
    } else if (reason.jointTag != null &&
        candidate.jointFriendlyTags.contains(reason.jointTag)) {
      parts.add(_localizedJointTag(reason.jointTag!, isEn: isEn));
    } else if (reason == SwapReason.lowerFatigue) {
      parts.add(isEn ? 'Lower fatigue' : 'Menor fatiga');
    } else if (reason == SwapReason.equipmentUnavailable) {
      final equip = _localizedEquipment(candidate.equipment, isEn: isEn);
      parts.add(isEn ? 'Uses $equip' : 'Cambia a $equip');
    }

    if (preferredEnvironment != null && sameEnvironment) {
      final env = _localizedEnvironment(candidate.environment, isEn: isEn);
      parts.add(isEn ? '$env ready' : 'Entorno $env');
    } else if (!jointSafeMode && isLowImpact && parts.length < 2) {
      parts.add(isEn ? 'Low joint impact' : 'Bajo impacto articular');
    }

    return parts.join(' · ');
  }

  static String _localizedEquipment(EquipmentType type, {required bool isEn}) {
    if (!isEn) {
      return type.label;
    }
    return switch (type) {
      EquipmentType.barbell => 'Barbell',
      EquipmentType.dumbbells => 'Dumbbells',
      EquipmentType.cable => 'Cable',
      EquipmentType.machine => 'Machine',
      EquipmentType.bodyweight => 'Bodyweight',
      EquipmentType.band => 'Band',
      EquipmentType.kettlebell => 'Kettlebell',
    };
  }

  static String _localizedEnvironment(
    ExerciseEnvironment env, {
    required bool isEn,
  }) {
    if (!isEn) {
      return env.label;
    }
    return switch (env) {
      ExerciseEnvironment.gym => 'Gym',
      ExerciseEnvironment.park => 'Park',
      ExerciseEnvironment.home => 'Home',
      ExerciseEnvironment.pool => 'Pool',
    };
  }

  static String _localizedJointTag(String tag, {required bool isEn}) {
    if (!isEn) {
      return JointFriendlyTags.labelFor(tag);
    }
    return switch (tag) {
      JointFriendlyTags.lowBackSafe => 'Low-back safe',
      JointFriendlyTags.wristFriendly => 'Wrist-friendly',
      JointFriendlyTags.kneeFriendly => 'Knee-friendly',
      JointFriendlyTags.shoulderFriendly => 'Shoulder-friendly',
      JointFriendlyTags.elbowFriendly => 'Elbow-friendly',
      _ => tag.replaceAll('_', ' '),
    };
  }

  int _fatigueRank(FatigueLevel level) {
    return switch (level) {
      FatigueLevel.low => 0,
      FatigueLevel.medium => 1,
      FatigueLevel.high => 2,
    };
  }
}
