/// Perfil físico y preferencia de protección articular del usuario.
class UserBodyProfile {
  const UserBodyProfile({
    this.bodyWeightKg,
    this.heightCm,
    this.preferJointSafeExercises = false,
  });

  static const double highBmiThreshold = 30.0;

  final double? bodyWeightKg;
  final double? heightCm;
  final bool preferJointSafeExercises;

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

  /// Verdadero cuando el IMC es ≥ 30 (activa protección articular preventiva).
  bool get isHighBmi {
    final value = bmi;
    return value != null && value >= highBmiThreshold;
  }

  /// Verdadero cuando debe priorizarse bajo impacto por preferencia o IMC ≥ 30.
  bool get shouldProtectJoints => preferJointSafeExercises || isHighBmi;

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
  }) {
    return UserBodyProfile(
      bodyWeightKg: clearBodyWeight ? null : (bodyWeightKg ?? this.bodyWeightKg),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      preferJointSafeExercises:
          preferJointSafeExercises ?? this.preferJointSafeExercises,
    );
  }
}
