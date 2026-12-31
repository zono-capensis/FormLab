import 'exercise.dart';
import 'routine.dart';

/// Prescripción estructurada de un ejercicio dentro de un programa prediseñado.
class PresetProgramExercise {
  const PresetProgramExercise({
    required this.exerciseId,
    required this.targetSets,
    required this.targetRepMin,
    required this.targetRepMax,
    required this.targetRir,
    required this.restSeconds,
    this.weightIncrementKg,
  });

  final String exerciseId;
  final int targetSets;
  final int targetRepMin;
  final int targetRepMax;
  final int targetRir;
  final int restSeconds;
  final double? weightIncrementKg;

  String get targetRepsLabel => targetRepMin == targetRepMax
      ? '$targetRepMin'
      : '$targetRepMin-$targetRepMax';
}

/// Día de entrenamiento dentro de un programa prediseñado.
class PresetProgramDay {
  const PresetProgramDay({
    required this.dayIndex,
    required this.nameEs,
    required this.nameEn,
    required this.focusEs,
    required this.focusEn,
    required this.exercises,
  });

  final int dayIndex;
  final String nameEs;
  final String nameEn;
  final String focusEs;
  final String focusEn;
  final List<PresetProgramExercise> exercises;

  String localizedName(String languageCode) =>
      languageCode == 'en' ? nameEn : nameEs;

  String localizedFocus(String languageCode) =>
      languageCode == 'en' ? focusEn : focusEs;

  int get totalSets =>
      exercises.fold<int>(0, (sum, item) => sum + item.targetSets);
}

/// Programa prediseñado completo con periodización, RIR y semana de descarga.
class PresetProgram {
  const PresetProgram({
    required this.id,
    required this.nameEs,
    required this.nameEn,
    required this.subtitleEs,
    required this.subtitleEn,
    required this.descriptionEs,
    required this.descriptionEn,
    required this.progressionSummaryEs,
    required this.progressionSummaryEn,
    required this.durationWeeks,
    required this.daysPerWeek,
    required this.estimatedMinutes,
    required this.goal,
    required this.difficulty,
    required this.targetRirRange,
    required this.includeDeloadWeek,
    required this.days,
    this.isLowImpactFocused = false,
  });

  final String id;
  final String nameEs;
  final String nameEn;
  final String subtitleEs;
  final String subtitleEn;
  final String descriptionEs;
  final String descriptionEn;
  final String progressionSummaryEs;
  final String progressionSummaryEn;
  final int durationWeeks;
  final int daysPerWeek;
  final int estimatedMinutes;
  final RoutineGoal goal;
  final ExerciseDifficulty difficulty;
  final String targetRirRange;
  final bool includeDeloadWeek;
  final bool isLowImpactFocused;
  final List<PresetProgramDay> days;

  String localizedName(String languageCode) =>
      languageCode == 'en' ? nameEn : nameEs;

  String localizedSubtitle(String languageCode) =>
      languageCode == 'en' ? subtitleEn : subtitleEs;

  String localizedDescription(String languageCode) =>
      languageCode == 'en' ? descriptionEn : descriptionEs;

  String localizedProgressionSummary(String languageCode) =>
      languageCode == 'en' ? progressionSummaryEn : progressionSummaryEs;
}
