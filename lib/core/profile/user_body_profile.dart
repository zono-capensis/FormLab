import '../../features/workout/domain/routine.dart';
import 'body_composition_classifier.dart';

/// Objetivo físico/nutricional compartido con MacroLab.
enum TrainingGoal {
  fatLoss('fat_loss'),
  recomposition('recomposition'),
  muscleGain('muscle_gain'),
  maintenance('maintenance');

  const TrainingGoal(this.storageValue);

  final String storageValue;

  RoutineGoal toRoutineGoal() {
    return switch (this) {
      TrainingGoal.fatLoss => RoutineGoal.recomposition,
      TrainingGoal.recomposition => RoutineGoal.recomposition,
      TrainingGoal.muscleGain => RoutineGoal.hypertrophy,
      TrainingGoal.maintenance => RoutineGoal.strength,
    };
  }

  static TrainingGoal? fromStorage(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return switch (normalized) {
      'fat_loss' ||
      'fatloss' ||
      'cut' ||
      'cutting' ||
      'lose_fat' ||
      'perdida_grasa' ||
      'definicion' => TrainingGoal.fatLoss,
      'recomposition' ||
      'recomp' ||
      'recomposicion' => TrainingGoal.recomposition,
      'muscle_gain' ||
      'musclegain' ||
      'bulk' ||
      'bulking' ||
      'hypertrophy' ||
      'ganancia' ||
      'ganancia_muscular' ||
      'hipertrofia' => TrainingGoal.muscleGain,
      'maintenance' ||
      'maintain' ||
      'mantenimiento' => TrainingGoal.maintenance,
      _ => null,
    };
  }
}

/// Nivel estimado de base muscular / experiencia de fuerza.
enum MuscleLevel {
  beginner('beginner'),
  intermediate('intermediate'),
  advanced('advanced');

  const MuscleLevel(this.storageValue);

  final String storageValue;

  static MuscleLevel? fromStorage(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return switch (normalized) {
      'beginner' ||
      'novice' ||
      'principiante' ||
      'bajo' => MuscleLevel.beginner,
      'intermediate' || 'intermedio' || 'medio' => MuscleLevel.intermediate,
      'advanced' || 'avanzado' || 'alto' => MuscleLevel.advanced,
      _ => null,
    };
  }
}

/// Selector rápido de composición corporal cuando el usuario no conoce su % exacto de grasa.
enum SelfAssessedBodyComp {
  leanAthletic('lean_athletic'),
  average('average'),
  highBodyFat('high_body_fat');

  const SelfAssessedBodyComp(this.storageValue);

  final String storageValue;

  static SelfAssessedBodyComp? fromStorage(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return switch (normalized) {
      'lean_athletic' ||
      'lean' ||
      'athletic' ||
      'definido' => SelfAssessedBodyComp.leanAthletic,
      'average' || 'moderate' || 'promedio' => SelfAssessedBodyComp.average,
      'high_body_fat' ||
      'overweight' ||
      'high_fat' ||
      'sobrepeso' => SelfAssessedBodyComp.highBodyFat,
      _ => null,
    };
  }
}

/// Perfil físico, composición corporal y preferencia de protección articular.
class UserBodyProfile {
  const UserBodyProfile({
    this.bodyWeightKg,
    this.heightCm,
    this.preferJointSafeExercises = false,
    this.bodyFatPercent,
    this.trainingGoal,
    this.muscleLevel,
    this.selfAssessedBodyComp,
    this.macrolabSyncedAt,
    this.profileUpdatedAt,
  });

  static const double highBmiThreshold = 30.0;

  final double? bodyWeightKg;
  final double? heightCm;
  final bool preferJointSafeExercises;
  final double? bodyFatPercent;
  final TrainingGoal? trainingGoal;
  final MuscleLevel? muscleLevel;
  final SelfAssessedBodyComp? selfAssessedBodyComp;
  final DateTime? macrolabSyncedAt;
  final DateTime? profileUpdatedAt;

  /// Índice de Masa Corporal (IMC / BMI) cuando existen peso y estatura válidos.
  double? get bmi {
    final weight = bodyWeightKg;
    final height = heightCm;
    if (weight == null || height == null || weight <= 0 || height <= 0) {
      return null;
    }
    final heightMeters = height / 100.0;
    return weight / (heightMeters * heightMeters);
  }

  /// Verdadero cuando el IMC es ≥ 30.
  bool get isHighBmi {
    final value = bmi;
    return value != null && value >= highBmiThreshold;
  }

  /// Indica si el perfil contiene datos configurados para personalizar recomendaciones.
  bool get hasCompositionData =>
      bodyWeightKg != null ||
      heightCm != null ||
      bodyFatPercent != null ||
      trainingGoal != null ||
      muscleLevel != null ||
      selfAssessedBodyComp != null ||
      preferJointSafeExercises;

  /// Indica si el perfil ha sido sincronizado alguna vez desde MacroLab.
  bool get isSyncedFromMacroLab => macrolabSyncedAt != null;

  /// Clasificación inteligente de composición corporal (más allá del IMC puro).
  BodyCompositionAssessment get compositionAssessment =>
      const BodyCompositionClassifier().classify(this);

  /// Verdadero cuando debe priorizarse bajo impacto por preferencia o composición corporal.
  ///
  /// A diferencia de un filtro puramente basado en IMC, no penaliza falsamente
  /// a personas musculosas con IMC ≥ 30 pero bajo % de grasa o composición atlética.
  bool get shouldProtectJoints => compositionAssessment.recommendLowImpact;

  /// Peso corporal efectivo usado en estimaciones calóricas (75 kg por defecto).
  double get effectiveBodyWeightKg =>
      (bodyWeightKg != null && bodyWeightKg! >= 30 && bodyWeightKg! <= 300)
      ? bodyWeightKg!
      : 75.0;

  UserBodyProfile copyWith({
    double? bodyWeightKg,
    bool clearBodyWeight = false,
    double? heightCm,
    bool clearHeight = false,
    bool? preferJointSafeExercises,
    double? bodyFatPercent,
    bool clearBodyFatPercent = false,
    TrainingGoal? trainingGoal,
    bool clearTrainingGoal = false,
    MuscleLevel? muscleLevel,
    bool clearMuscleLevel = false,
    SelfAssessedBodyComp? selfAssessedBodyComp,
    bool clearSelfAssessedBodyComp = false,
    DateTime? macrolabSyncedAt,
    bool clearMacrolabSyncedAt = false,
    DateTime? profileUpdatedAt,
    bool clearProfileUpdatedAt = false,
  }) {
    return UserBodyProfile(
      bodyWeightKg: clearBodyWeight
          ? null
          : (bodyWeightKg ?? this.bodyWeightKg),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      preferJointSafeExercises:
          preferJointSafeExercises ?? this.preferJointSafeExercises,
      bodyFatPercent: clearBodyFatPercent
          ? null
          : (bodyFatPercent ?? this.bodyFatPercent),
      trainingGoal: clearTrainingGoal
          ? null
          : (trainingGoal ?? this.trainingGoal),
      muscleLevel: clearMuscleLevel ? null : (muscleLevel ?? this.muscleLevel),
      selfAssessedBodyComp: clearSelfAssessedBodyComp
          ? null
          : (selfAssessedBodyComp ?? this.selfAssessedBodyComp),
      macrolabSyncedAt: clearMacrolabSyncedAt
          ? null
          : (macrolabSyncedAt ?? this.macrolabSyncedAt),
      profileUpdatedAt: clearProfileUpdatedAt
          ? null
          : (profileUpdatedAt ?? this.profileUpdatedAt),
    );
  }
}
