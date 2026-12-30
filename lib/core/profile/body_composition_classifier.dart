import 'user_body_profile.dart';

/// Nivel de composición corporal estimado a partir de peso, altura, % grasa y musculatura.
enum BodyCompositionTier {
  unclassified,
  leanMuscular,
  recompositionBalanced,
  highFatOverweight,
}

/// Estrategia de selección y adaptación de ejercicios derivada de la composición corporal.
enum ExerciseRecommendationStrategy {
  standard,
  lowImpactJointSafe,
  recompositionControlled,
  hypertrophyHeavyCompounds,
}

/// Resultado estructurado del clasificador de composición corporal.
class BodyCompositionAssessment {
  const BodyCompositionAssessment({
    required this.tier,
    required this.strategy,
    required this.recommendLowImpact,
    required this.allowHeavyCompounds,
    required this.isHighBmiMuscularOverride,
    required this.recommendedCardioTypes,
    required this.suggestedRestSecondsMin,
    required this.suggestedRestSecondsMax,
  });

  final BodyCompositionTier tier;
  final ExerciseRecommendationStrategy strategy;

  /// Prioriza ejercicios `ImpactLevel.low`, máquinas guiadas, poleas y piscina.
  final bool recommendLowImpact;

  /// Permite compuestos pesados (`medium`/`high` demand) y progresión agresiva de carga.
  final bool allowHeavyCompounds;

  /// Verdadero cuando el IMC es ≥ 30 pero la composición indica base muscular/bajo % grasa
  /// (evitando activar bajo impacto obligatorio por error).
  final bool isHighBmiMuscularOverride;

  /// Opciones de cardio sugeridas según la estrategia (ej. `elliptical`, `walk`, `bike`, `pool`).
  final List<String> recommendedCardioTypes;

  /// Rango orientativo de descansos entre series efectivas.
  final int suggestedRestSecondsMin;
  final int suggestedRestSecondsMax;
}

/// Clasificador puro en Dart que combina `bodyWeightKg`, `heightCm`, `bodyFatPercent`,
/// `muscleLevel` y `selfAssessedBodyComp` para ir más allá del IMC tradicional.
class BodyCompositionClassifier {
  const BodyCompositionClassifier();

  BodyCompositionAssessment classify(UserBodyProfile profile) {
    final bmi = profile.bmi;
    final bodyFat = profile.bodyFatPercent;
    final muscle = profile.muscleLevel;
    final selfComp = profile.selfAssessedBodyComp;
    final goal = profile.trainingGoal;

    final BodyCompositionTier tier = _resolveTier(
      bmi: bmi,
      bodyFat: bodyFat,
      muscle: muscle,
      selfComp: selfComp,
    );

    final isHighBmiMuscularOverride =
        profile.isHighBmi &&
        !profile.preferJointSafeExercises &&
        tier != BodyCompositionTier.highFatOverweight;

    final recommendLowImpact =
        profile.preferJointSafeExercises ||
        tier == BodyCompositionTier.highFatOverweight;

    final ExerciseRecommendationStrategy strategy;
    if (recommendLowImpact) {
      strategy = ExerciseRecommendationStrategy.lowImpactJointSafe;
    } else if (goal == TrainingGoal.muscleGain ||
        (tier == BodyCompositionTier.leanMuscular &&
            goal != TrainingGoal.recomposition &&
            goal != TrainingGoal.fatLoss)) {
      strategy = ExerciseRecommendationStrategy.hypertrophyHeavyCompounds;
    } else if (goal == TrainingGoal.recomposition ||
        goal == TrainingGoal.fatLoss ||
        tier == BodyCompositionTier.recompositionBalanced) {
      strategy = ExerciseRecommendationStrategy.recompositionControlled;
    } else {
      strategy = ExerciseRecommendationStrategy.standard;
    }

    final allowHeavyCompounds = !recommendLowImpact;

    final recommendedCardio = switch (strategy) {
      ExerciseRecommendationStrategy.lowImpactJointSafe => const <String>[
        'elliptical',
        'walk',
        'bike',
        'pool',
      ],
      ExerciseRecommendationStrategy.recompositionControlled => const <String>[
        'treadmill',
        'elliptical',
        'bike',
      ],
      ExerciseRecommendationStrategy.hypertrophyHeavyCompounds ||
      ExerciseRecommendationStrategy.standard => const <String>[
        'walk',
        'bike',
        'treadmill',
      ],
    };

    final (restMin, restMax) = switch (strategy) {
      ExerciseRecommendationStrategy.lowImpactJointSafe => (60, 90),
      ExerciseRecommendationStrategy.recompositionControlled => (60, 90),
      ExerciseRecommendationStrategy.hypertrophyHeavyCompounds => (90, 150),
      ExerciseRecommendationStrategy.standard => (75, 120),
    };

    return BodyCompositionAssessment(
      tier: tier,
      strategy: strategy,
      recommendLowImpact: recommendLowImpact,
      allowHeavyCompounds: allowHeavyCompounds,
      isHighBmiMuscularOverride: isHighBmiMuscularOverride,
      recommendedCardioTypes: recommendedCardio,
      suggestedRestSecondsMin: restMin,
      suggestedRestSecondsMax: restMax,
    );
  }

  BodyCompositionTier _resolveTier({
    required double? bmi,
    required double? bodyFat,
    required MuscleLevel? muscle,
    required SelfAssessedBodyComp? selfComp,
  }) {
    // 1. El % de grasa corporal medido tiene la máxima prioridad (supera al IMC).
    if (bodyFat != null && bodyFat > 0 && bodyFat < 70) {
      final highFatCutoff = muscle == MuscleLevel.beginner ? 25.0 : 28.0;
      final leanCutoff = muscle == MuscleLevel.advanced ? 20.0 : 18.0;
      if (bodyFat >= highFatCutoff) {
        return BodyCompositionTier.highFatOverweight;
      }
      if (bodyFat <= leanCutoff) {
        return BodyCompositionTier.leanMuscular;
      }
      return BodyCompositionTier.recompositionBalanced;
    }

    // 2. Si el usuario eligió su composición percibida (cuando no conoce su % exacto).
    if (selfComp != null) {
      return switch (selfComp) {
        SelfAssessedBodyComp.highBodyFat =>
          BodyCompositionTier.highFatOverweight,
        SelfAssessedBodyComp.leanAthletic => BodyCompositionTier.leanMuscular,
        SelfAssessedBodyComp.average =>
          BodyCompositionTier.recompositionBalanced,
      };
    }

    // 3. Fallback inteligente con IMC + nivel muscular.
    if (bmi != null) {
      if (bmi >= UserBodyProfile.highBmiThreshold) {
        // Un levantador avanzado con IMC >= 30 sin sobrepeso declarado no debe
        // ser penalizado automáticamente como principiante de alto impacto.
        if (muscle == MuscleLevel.advanced) {
          return BodyCompositionTier.recompositionBalanced;
        }
        return BodyCompositionTier.highFatOverweight;
      }
      if (bmi >= 25.0) {
        return muscle == MuscleLevel.advanced
            ? BodyCompositionTier.leanMuscular
            : BodyCompositionTier.recompositionBalanced;
      }
      if (muscle == MuscleLevel.intermediate ||
          muscle == MuscleLevel.advanced) {
        return BodyCompositionTier.leanMuscular;
      }
      return BodyCompositionTier.recompositionBalanced;
    }

    if (muscle == MuscleLevel.advanced) {
      return BodyCompositionTier.leanMuscular;
    }

    return BodyCompositionTier.unclassified;
  }
}
