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
    this.targetRepMin,
    this.targetRepMax,
    this.weightIncrementKg,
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
  final int? targetRepMin;
  final int? targetRepMax;
  final double? weightIncrementKg;
  final int restSeconds;

  /// Referencia opcional hidratada del catálogo local (`exercises`).
  final Exercise? exercise;

  String get displayName => exercise?.name ?? exerciseId;

  /// Límite inferior efectivo del rango de repeticiones (ej. 8 en "8-12").
  int get effectiveRepMin => targetRepMin ?? parseRepRange(targetReps).$1;

  /// Límite superior efectivo del rango de repeticiones (ej. 12 en "8-12").
  int get effectiveRepMax => targetRepMax ?? parseRepRange(targetReps).$2;

  /// Incremento de carga por defecto según equipo/patrón (2.5 kg barra/compuestos, 1.25 kg aislados/mancuernas).
  double get effectiveWeightIncrementKg {
    if (weightIncrementKg != null && weightIncrementKg! > 0) {
      return weightIncrementKg!;
    }
    return defaultWeightIncrementFor(exercise);
  }

  static (int, int) parseRepRange(String raw) {
    final matches = RegExp(r'\d+').allMatches(raw).toList(growable: false);
    if (matches.isEmpty) {
      return (8, 12);
    }
    final first = int.tryParse(matches.first.group(0)!) ?? 8;
    if (matches.length == 1) {
      return (first, first);
    }
    final second = int.tryParse(matches[1].group(0)!) ?? first;
    return first <= second ? (first, second) : (second, first);
  }

  static double defaultWeightIncrementFor(Exercise? exercise) {
    if (exercise == null) {
      return 2.5;
    }
    if (exercise.equipment == EquipmentType.barbell) {
      return 2.5;
    }
    if (exercise.movementPattern == MovementPattern.isolation ||
        exercise.equipment == EquipmentType.dumbbells ||
        exercise.equipment == EquipmentType.band) {
      return 1.25;
    }
    return 2.5;
  }

  Map<String, Object?> toMap({int? overrideRoutineId}) {
    final parsed = parseRepRange(targetReps);
    return <String, Object?>{
      if (id != null) DatabaseTables.routineExerciseId: id,
      DatabaseTables.routineExerciseRoutineId: overrideRoutineId ?? routineId,
      DatabaseTables.routineExerciseDayIndex: dayIndex,
      DatabaseTables.routineExerciseDayName: dayName,
      DatabaseTables.routineExerciseExerciseId: exerciseId,
      DatabaseTables.routineExerciseOrderIndex: orderIndex,
      DatabaseTables.routineExerciseTargetSets: targetSets,
      DatabaseTables.routineExerciseTargetReps: targetReps,
      DatabaseTables.routineExerciseTargetRepMin: targetRepMin ?? parsed.$1,
      DatabaseTables.routineExerciseTargetRepMax: targetRepMax ?? parsed.$2,
      DatabaseTables.routineExerciseWeightIncrementKg:
          weightIncrementKg ?? defaultWeightIncrementFor(exercise),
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
      targetRepMin: map[DatabaseTables.routineExerciseTargetRepMin] as int?,
      targetRepMax: map[DatabaseTables.routineExerciseTargetRepMax] as int?,
      weightIncrementKg:
          (map[DatabaseTables.routineExerciseWeightIncrementKg] as num?)
              ?.toDouble(),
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
    int? targetRepMin,
    int? targetRepMax,
    double? weightIncrementKg,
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
      targetRepMin: targetRepMin ?? this.targetRepMin,
      targetRepMax: targetRepMax ?? this.targetRepMax,
      weightIncrementKg: weightIncrementKg ?? this.weightIncrementKg,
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
