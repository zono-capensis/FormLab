import '../../../core/database/database_tables.dart';
import 'exercise.dart';

/// Objetivo principal de entrenamiento de una rutina.
enum RoutineGoal {
  recomposition('recomposicion', 'Recomposición'),
  strength('fuerza', 'Fuerza'),
  hypertrophy('hipertrofia', 'Hipertrofia'),
  endurance('resistencia', 'Resistencia');

  const RoutineGoal(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static RoutineGoal fromDbValue(String value) {
    return RoutineGoal.values.firstWhere(
      (goal) => goal.dbValue == value,
      orElse: () => RoutineGoal.recomposition,
    );
  }
}

/// Ejercicio asignado a un día concreto de una rutina con su prescripción.
class RoutineExercise {
  const RoutineExercise({
    this.id,
    this.routineId,
    required this.dayIndex,
    required this.dayName,
    required this.exerciseId,
    required this.orderIndex,
    required this.targetSets,
    required this.targetReps,
    required this.restSeconds,
    this.exercise,
  });

  final int? id;
  final int? routineId;

  /// Índice 1-based del día dentro de la rutina (1..N).
  final int dayIndex;
  final String dayName;
  final String exerciseId;

  /// Posición 0-based del ejercicio dentro del día.
  final int orderIndex;
  final int targetSets;
  final String targetReps;
  final int restSeconds;

  /// Referencia opcional hidratada del catálogo local (`exercises`).
  final Exercise? exercise;

  String get displayName => exercise?.name ?? exerciseId;

  Map<String, Object?> toMap({int? overrideRoutineId}) {
    return <String, Object?>{
      if (id != null) DatabaseTables.routineExerciseId: id,
      DatabaseTables.routineExerciseRoutineId: overrideRoutineId ?? routineId,
      DatabaseTables.routineExerciseDayIndex: dayIndex,
      DatabaseTables.routineExerciseDayName: dayName,
      DatabaseTables.routineExerciseExerciseId: exerciseId,
      DatabaseTables.routineExerciseOrderIndex: orderIndex,
      DatabaseTables.routineExerciseTargetSets: targetSets,
      DatabaseTables.routineExerciseTargetReps: targetReps,
      DatabaseTables.routineExerciseRestSeconds: restSeconds,
    };
  }

  factory RoutineExercise.fromMap(
    Map<String, Object?> map, {
    Exercise? exercise,
  }) {
    return RoutineExercise(
      id: map[DatabaseTables.routineExerciseId] as int?,
      routineId: map[DatabaseTables.routineExerciseRoutineId] as int?,
      dayIndex: map[DatabaseTables.routineExerciseDayIndex] as int,
      dayName: map[DatabaseTables.routineExerciseDayName] as String,
      exerciseId: map[DatabaseTables.routineExerciseExerciseId] as String,
      orderIndex: map[DatabaseTables.routineExerciseOrderIndex] as int,
      targetSets: map[DatabaseTables.routineExerciseTargetSets] as int,
      targetReps: map[DatabaseTables.routineExerciseTargetReps] as String,
      restSeconds: map[DatabaseTables.routineExerciseRestSeconds] as int,
      exercise: exercise,
    );
  }

  RoutineExercise copyWith({
    int? id,
    int? routineId,
    int? dayIndex,
    String? dayName,
    String? exerciseId,
    int? orderIndex,
    int? targetSets,
    String? targetReps,
    int? restSeconds,
    Exercise? exercise,
  }) {
    return RoutineExercise(
      id: id ?? this.id,
      routineId: routineId ?? this.routineId,
      dayIndex: dayIndex ?? this.dayIndex,
      dayName: dayName ?? this.dayName,
      exerciseId: exerciseId ?? this.exerciseId,
      orderIndex: orderIndex ?? this.orderIndex,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      restSeconds: restSeconds ?? this.restSeconds,
      exercise: exercise ?? this.exercise,
    );
  }
}

/// Agrupación lógica de los ejercicios correspondientes a un día de la rutina.
class RoutineDay {
  const RoutineDay({
    required this.dayIndex,
    required this.dayName,
    required this.exercises,
  });

  final int dayIndex;
  final String dayName;
  final List<RoutineExercise> exercises;

  int get totalSets => exercises.fold<int>(
        0,
        (sum, item) => sum + item.targetSets,
      );

  RoutineDay copyWith({
    int? dayIndex,
    String? dayName,
    List<RoutineExercise>? exercises,
  }) {
    return RoutineDay(
      dayIndex: dayIndex ?? this.dayIndex,
      dayName: dayName ?? this.dayName,
      exercises: exercises ?? this.exercises,
    );
  }
}

/// Entidad raíz de una rutina de entrenamiento (manual o generada offline).
class Routine {
  const Routine({
    this.id,
    required this.name,
    required this.description,
    required this.goal,
    required this.daysPerWeek,
    required this.estimatedMinutes,
    required this.isGenerated,
    required this.createdAt,
    this.days = const <RoutineDay>[],
  });

  final int? id;
  final String name;
  final String description;
  final RoutineGoal goal;
  final int daysPerWeek;
  final int estimatedMinutes;
  final bool isGenerated;
  final DateTime createdAt;
  final List<RoutineDay> days;

  int get totalExercises => days.fold<int>(
        0,
        (sum, day) => sum + day.exercises.length,
      );

  int get totalSets => days.fold<int>(
        0,
        (sum, day) => sum + day.totalSets,
      );

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.routineId: id,
      DatabaseTables.routineName: name,
      DatabaseTables.routineDescription: description,
      DatabaseTables.routineGoal: goal.dbValue,
      DatabaseTables.routineDaysPerWeek: daysPerWeek,
      DatabaseTables.routineEstimatedMinutes: estimatedMinutes,
      DatabaseTables.routineIsGenerated: isGenerated ? 1 : 0,
      DatabaseTables.routineCreatedAt: createdAt.toIso8601String(),
    };
  }

  factory Routine.fromMap(
    Map<String, Object?> map, {
    List<RoutineDay> days = const <RoutineDay>[],
  }) {
    return Routine(
      id: map[DatabaseTables.routineId] as int?,
      name: map[DatabaseTables.routineName] as String,
      description: map[DatabaseTables.routineDescription] as String,
      goal: RoutineGoal.fromDbValue(map[DatabaseTables.routineGoal] as String),
      daysPerWeek: map[DatabaseTables.routineDaysPerWeek] as int,
      estimatedMinutes: map[DatabaseTables.routineEstimatedMinutes] as int,
      isGenerated: (map[DatabaseTables.routineIsGenerated] as int) == 1,
      createdAt: DateTime.parse(map[DatabaseTables.routineCreatedAt] as String),
      days: days,
    );
  }

  Routine copyWith({
    int? id,
    String? name,
    String? description,
    RoutineGoal? goal,
    int? daysPerWeek,
    int? estimatedMinutes,
    bool? isGenerated,
    DateTime? createdAt,
    List<RoutineDay>? days,
  }) {
    return Routine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      goal: goal ?? this.goal,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      isGenerated: isGenerated ?? this.isGenerated,
      createdAt: createdAt ?? this.createdAt,
      days: days ?? this.days,
    );
  }
}
