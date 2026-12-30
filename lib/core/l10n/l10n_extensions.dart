import 'package:material_ui/material_ui.dart';

import '../../features/mobility/domain/mobility_routine.dart';
import '../../features/progress/domain/body_measurement.dart';
import '../../features/progress/domain/muscle_recovery_service.dart';
import '../../features/progress/domain/progress_analytics.dart';
import '../../features/workout/domain/cardio_session.dart';
import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/exercise_adaptation_service.dart';
import '../../features/workout/domain/routine.dart';
import '../../features/workout/domain/routine_generator_service.dart';
import '../../features/workout/domain/workout_session.dart';
import '../../l10n/app_localizations.dart';
import '../database/models/daily_checkin.dart';

/// Acceso directo a `AppLocalizations` desde cualquier `BuildContext`.
extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension MuscleGroupL10n on MuscleGroup {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      MuscleGroup.chest => l10n.muscleChest,
      MuscleGroup.back => l10n.muscleBack,
      MuscleGroup.shoulders => l10n.muscleShoulders,
      MuscleGroup.quads => l10n.muscleQuads,
      MuscleGroup.hamstringsGlutes => l10n.muscleHamstringsGlutes,
      MuscleGroup.biceps => l10n.muscleBiceps,
      MuscleGroup.triceps => l10n.muscleTriceps,
      MuscleGroup.core => l10n.muscleCore,
    };
  }
}

extension MovementPatternL10n on MovementPattern {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      MovementPattern.horizontalPush => l10n.patternHorizontalPush,
      MovementPattern.verticalPush => l10n.patternVerticalPush,
      MovementPattern.horizontalPull => l10n.patternHorizontalPull,
      MovementPattern.verticalPull => l10n.patternVerticalPull,
      MovementPattern.kneeDominant => l10n.patternKneeDominant,
      MovementPattern.hipHinge => l10n.patternHipHinge,
      MovementPattern.core => l10n.patternCore,
      MovementPattern.isolation => l10n.patternIsolation,
      MovementPattern.lowImpactCardio => l10n.patternLowImpactCardio,
    };
  }
}

extension EquipmentTypeL10n on EquipmentType {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      EquipmentType.barbell => l10n.equipBarbell,
      EquipmentType.dumbbells => l10n.equipDumbbells,
      EquipmentType.cable => l10n.equipCable,
      EquipmentType.machine => l10n.equipMachine,
      EquipmentType.bodyweight => l10n.equipBodyweight,
      EquipmentType.band => l10n.equipBand,
      EquipmentType.kettlebell => l10n.equipKettlebell,
    };
  }
}

extension ExerciseDifficultyL10n on ExerciseDifficulty {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ExerciseDifficulty.beginner => l10n.difficultyBeginner,
      ExerciseDifficulty.intermediate => l10n.difficultyIntermediate,
      ExerciseDifficulty.advanced => l10n.difficultyAdvanced,
    };
  }
}

extension GeneratorEquipmentOptionL10n on GeneratorEquipmentOption {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      GeneratorEquipmentOption.fullGym => l10n.equipFullGym,
      GeneratorEquipmentOption.dumbbells => l10n.equipDumbbells,
      GeneratorEquipmentOption.cables => l10n.equipCable,
      GeneratorEquipmentOption.bodyweight => l10n.equipBodyweight,
      GeneratorEquipmentOption.bands => l10n.equipBand,
      GeneratorEquipmentOption.kettlebells => l10n.equipKettlebell,
    };
  }
}

extension FatigueLevelL10n on FatigueLevel {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      FatigueLevel.low => l10n.fatigueLow,
      FatigueLevel.medium => l10n.fatigueMedium,
      FatigueLevel.high => l10n.fatigueHigh,
    };
  }
}

extension RoutineGoalL10n on RoutineGoal {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      RoutineGoal.recomposition => l10n.goalRecomposition,
      RoutineGoal.strength => l10n.goalStrength,
      RoutineGoal.hypertrophy => l10n.goalHypertrophy,
      RoutineGoal.endurance => l10n.goalEndurance,
    };
  }
}

extension CardioTypeL10n on CardioType {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      CardioType.treadmill => l10n.cardioTreadmill,
      CardioType.walk => l10n.cardioWalk,
      CardioType.bike => l10n.cardioBike,
      CardioType.elliptical => l10n.cardioElliptical,
      CardioType.other => l10n.cardioOther,
    };
  }
}

extension SwapReasonL10n on SwapReason {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      SwapReason.equipmentUnavailable => l10n.swapReasonNoEquip,
      SwapReason.lowerFatigue => l10n.swapReasonLowerFatigue,
      SwapReason.lowBackSafe => l10n.swapReasonLowBack,
      SwapReason.wristFriendly => l10n.swapReasonWrists,
      SwapReason.kneeFriendly => l10n.swapReasonKnees,
    };
  }

  String localizedDescription(AppLocalizations l10n) {
    return switch (this) {
      SwapReason.equipmentUnavailable => l10n.swapReasonNoEquipDesc,
      SwapReason.lowerFatigue => l10n.swapReasonLowerFatigueDesc,
      SwapReason.lowBackSafe => l10n.swapReasonLowBackDesc,
      SwapReason.wristFriendly => l10n.swapReasonWristsDesc,
      SwapReason.kneeFriendly => l10n.swapReasonKneesDesc,
    };
  }
}

extension ReadinessLevelL10n on ReadinessLevel {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ReadinessLevel.pending => l10n.readinessPending,
      ReadinessLevel.optimal => l10n.readinessOptimalLabel,
      ReadinessLevel.moderate => l10n.readinessModerateLabel,
      ReadinessLevel.low => l10n.readinessLowLabel,
    };
  }

  String localizedRecommendation(AppLocalizations l10n) {
    return switch (this) {
      ReadinessLevel.pending => l10n.readinessPendingDesc,
      ReadinessLevel.optimal => l10n.readinessOptimalRec,
      ReadinessLevel.moderate => l10n.readinessModerateRec,
      ReadinessLevel.low => l10n.readinessLowRec,
    };
  }
}

extension MobilityCategoryL10n on MobilityCategory {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      MobilityCategory.neckBack => l10n.mobilityCatNeckBack,
      MobilityCategory.hips => l10n.mobilityCatHips,
      MobilityCategory.wrists => l10n.mobilityCatWrists,
      MobilityCategory.warmup => l10n.mobilityCatWarmup,
      MobilityCategory.cooldown => l10n.mobilityCatCooldown,
    };
  }
}

extension ProgressTimeRangeL10n on ProgressTimeRange {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ProgressTimeRange.days7 => l10n.progressRange7d,
      ProgressTimeRange.days30 => l10n.progressRange30d,
      ProgressTimeRange.days90 => l10n.progressRange90d,
      ProgressTimeRange.all => l10n.progressRangeAll,
    };
  }
}

extension ImpactLevelL10n on ImpactLevel {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ImpactLevel.low => l10n.impactLow,
      ImpactLevel.medium => l10n.impactMedium,
      ImpactLevel.high => l10n.impactHigh,
    };
  }
}

extension ExerciseEnvironmentL10n on ExerciseEnvironment {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ExerciseEnvironment.gym => l10n.envGym,
      ExerciseEnvironment.park => l10n.envPark,
      ExerciseEnvironment.home => l10n.envHome,
      ExerciseEnvironment.pool => l10n.envPool,
    };
  }
}

extension WorkoutSetTypeL10n on WorkoutSetType {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      WorkoutSetType.normal => l10n.setTypeNormal,
      WorkoutSetType.warmup => l10n.setTypeWarmup,
      WorkoutSetType.dropset => l10n.setTypeDropset,
      WorkoutSetType.failure => l10n.setTypeFailure,
      WorkoutSetType.myorep => l10n.setTypeMyorep,
    };
  }
}

extension BodyMuscleZoneL10n on BodyMuscleZone {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      BodyMuscleZone.chest => l10n.bodyZoneChest,
      BodyMuscleZone.back => l10n.bodyZoneBack,
      BodyMuscleZone.shoulders => l10n.bodyZoneShoulders,
      BodyMuscleZone.biceps => l10n.bodyZoneBiceps,
      BodyMuscleZone.triceps => l10n.bodyZoneTriceps,
      BodyMuscleZone.forearms => l10n.bodyZoneForearms,
      BodyMuscleZone.core => l10n.bodyZoneCore,
      BodyMuscleZone.quads => l10n.bodyZoneQuads,
      BodyMuscleZone.hamstrings => l10n.bodyZoneHamstrings,
      BodyMuscleZone.glutes => l10n.bodyZoneGlutes,
      BodyMuscleZone.calves => l10n.bodyZoneCalves,
    };
  }
}

extension MuscleRecoveryStatusL10n on MuscleRecoveryStatus {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      MuscleRecoveryStatus.fresh => l10n.bodyMapStatusFresh,
      MuscleRecoveryStatus.recovering => l10n.bodyMapStatusRecovering,
      MuscleRecoveryStatus.fatigued => l10n.bodyMapStatusFatigued,
    };
  }
}

extension BodyMeasurementFieldL10n on BodyMeasurementField {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      BodyMeasurementField.weightKg => l10n.bodyMetricWeight,
      BodyMeasurementField.bodyFatPercent => l10n.bodyMetricBodyFat,
      BodyMeasurementField.waistCm => l10n.bodyMetricWaist,
      BodyMeasurementField.chestCm => l10n.bodyMetricChest,
      BodyMeasurementField.armLeftCm => l10n.bodyMetricArmLeft,
      BodyMeasurementField.armRightCm => l10n.bodyMetricArmRight,
      BodyMeasurementField.thighLeftCm => l10n.bodyMetricThighLeft,
      BodyMeasurementField.thighRightCm => l10n.bodyMetricThighRight,
      BodyMeasurementField.hipCm => l10n.bodyMetricHip,
      BodyMeasurementField.neckCm => l10n.bodyMetricNeck,
    };
  }
}

extension ProgressPhotoAngleL10n on ProgressPhotoAngle {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      ProgressPhotoAngle.front => l10n.bodyPhotoAngleFront,
      ProgressPhotoAngle.side => l10n.bodyPhotoAngleSide,
      ProgressPhotoAngle.back => l10n.bodyPhotoAngleBack,
    };
  }
}

/// Traduce etiquetas técnicas de cuidado articular y zonas adoloridas.
abstract final class LocalizedTagHelpers {
  static String jointTagLabel(String tag, AppLocalizations l10n) {
    return switch (tag) {
      JointFriendlyTags.lowBackSafe => l10n.jointLowBackSafe,
      JointFriendlyTags.wristFriendly => l10n.jointWristFriendly,
      JointFriendlyTags.kneeFriendly => l10n.jointKneeFriendly,
      JointFriendlyTags.shoulderFriendly => l10n.jointShoulderFriendly,
      JointFriendlyTags.elbowFriendly => l10n.jointElbowFriendly,
      _ => tag.replaceAll('_', ' '),
    };
  }

  static String soreMuscleLabel(String canonical, AppLocalizations l10n) {
    return switch (canonical) {
      'Cuello / Espalda alta' => l10n.soreNeckUpperBack,
      'Zona lumbar' => l10n.soreLowerBack,
      'Pecho' => l10n.soreChest,
      'Hombros' => l10n.soreShoulders,
      'Cuádriceps' => l10n.soreQuads,
      'Femoral / Glúteo' => l10n.soreHamstringsGlutes,
      'Brazos / Muñecas' => l10n.soreArmsWrists,
      _ => canonical,
    };
  }
}
