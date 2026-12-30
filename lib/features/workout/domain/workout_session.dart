import '../../../core/database/database_tables.dart';

/// Tipo técnico de serie dentro de una sesión activa.
///
/// Las series [WorkoutSetType.warmup] quedan excluidas del volumen efectivo,
/// del 1RM estimado (Epley) y de los récords personales (PRs).
enum WorkoutSetType {
  normal('normal', 'Normal', ''),
  warmup('warmup', 'Calentamiento', 'W'),
  dropset('dropset', 'Drop set', 'D'),
  failure('failure', 'Al fallo', 'F'),
  myorep('myorep', 'Myo-rep', 'M');

  const WorkoutSetType(this.dbValue, this.label, this.shortCode);

  final String dbValue;
  final String label;
  final String shortCode;

  bool get countsTowardAnalytics => this != WorkoutSetType.warmup;

  static WorkoutSetType fromDbValue(String? value) {
    return WorkoutSetType.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => WorkoutSetType.normal,
    );
  }
}

/// Registro de una serie individual ejecutada dentro de una sesión de entrenamiento.
class WorkoutSet {
  const WorkoutSet({
    this.id,
    this.sessionId,
    required this.exerciseId,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    required this.isCompleted,
    this.completedAt,
    this.setType = WorkoutSetType.normal,
    this.supersetGroupId,
    this.rir,
    this.rpe,
  });

  final int? id;
  final int? sessionId;
  final String exerciseId;
  final int setNumber;
  final double weightKg;
  final int reps;
  final bool isCompleted;
  final DateTime? completedAt;
  final WorkoutSetType setType;
  final String? supersetGroupId;

  /// Repeticiones en reserva opcionales (0–5).
  final int? rir;

  /// Esfuerzo percibido opcional (5.0–10.0).
  final double? rpe;

  /// RIR efectivo derivado directamente de [rir] o convertido desde [rpe] (`10 - rpe`).
  int? get effectiveRir {
    if (rir != null) {
      return rir!.clamp(0, 5);
    }
    if (rpe != null) {
      return (10.0 - rpe!).round().clamp(0, 5);
    }
    return null;
  }

  /// RPE efectivo derivado de [rpe] o convertido desde [rir] (`10 - rir`).
  double? get effectiveRpe {
    if (rpe != null) {
      return rpe!.clamp(5.0, 10.0);
    }
    if (rir != null) {
      return (10 - rir!.clamp(0, 5)).toDouble();
    }
    return null;
  }

  /// Verdadero solo para series completadas efectivas (excluye `warmup`).
  bool get countsTowardEffectiveVolume =>
      isCompleted && setType.countsTowardAnalytics;

  /// Volumen efectivo en kg (`warmup` aporta 0 para no distorsionar métricas).
  double get volume => countsTowardEffectiveVolume ? weightKg * reps : 0;

  Map<String, Object?> toMap({int? overrideSessionId}) {
    return <String, Object?>{
      if (id != null) DatabaseTables.workoutSetId: id,
      DatabaseTables.workoutSetSessionId: overrideSessionId ?? sessionId,
      DatabaseTables.workoutSetExerciseId: exerciseId,
      DatabaseTables.workoutSetNumber: setNumber,
      DatabaseTables.workoutSetWeightKg: weightKg,
      DatabaseTables.workoutSetReps: reps,
      DatabaseTables.workoutSetIsCompleted: isCompleted ? 1 : 0,
      DatabaseTables.workoutSetCompletedAt: completedAt?.toIso8601String(),
      DatabaseTables.workoutSetType: setType.dbValue,
      DatabaseTables.workoutSetSupersetGroupId: supersetGroupId,
      DatabaseTables.workoutSetRir: rir,
      DatabaseTables.workoutSetRpe: rpe,
    };
  }

  factory WorkoutSet.fromMap(Map<String, Object?> map) {
    final completedAtRaw = map[DatabaseTables.workoutSetCompletedAt] as String?;
    return WorkoutSet(
      id: map[DatabaseTables.workoutSetId] as int?,
      sessionId: map[DatabaseTables.workoutSetSessionId] as int?,
      exerciseId: map[DatabaseTables.workoutSetExerciseId] as String,
      setNumber: map[DatabaseTables.workoutSetNumber] as int,
      weightKg: (map[DatabaseTables.workoutSetWeightKg] as num).toDouble(),
      reps: map[DatabaseTables.workoutSetReps] as int,
      isCompleted: (map[DatabaseTables.workoutSetIsCompleted] as int) == 1,
      completedAt: completedAtRaw != null
          ? DateTime.parse(completedAtRaw)
          : null,
      setType: WorkoutSetType.fromDbValue(
        map[DatabaseTables.workoutSetType] as String?,
      ),
      supersetGroupId: map[DatabaseTables.workoutSetSupersetGroupId] as String?,
      rir: map[DatabaseTables.workoutSetRir] as int?,
      rpe: (map[DatabaseTables.workoutSetRpe] as num?)?.toDouble(),
    );
  }

  WorkoutSet copyWith({
    int? id,
    int? sessionId,
    String? exerciseId,
    int? setNumber,
    double? weightKg,
    int? reps,
    bool? isCompleted,
    DateTime? completedAt,
    WorkoutSetType? setType,
    String? supersetGroupId,
    int? rir,
    double? rpe,
  }) {
    return WorkoutSet(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      exerciseId: exerciseId ?? this.exerciseId,
      setNumber: setNumber ?? this.setNumber,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      setType: setType ?? this.setType,
      supersetGroupId: supersetGroupId ?? this.supersetGroupId,
      rir: rir ?? this.rir,
      rpe: rpe ?? this.rpe,
    );
  }
}

/// Sesión completada de entrenamiento de fuerza (de rutina o entreno libre).
class WorkoutSession {
  const WorkoutSession({
    this.id,
    this.routineId,
    required this.routineDayName,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    required this.totalVolume,
    required this.estimatedCalories,
    this.notes,
    this.sets = const <WorkoutSet>[],
  });

  final int? id;
  final int? routineId;
  final String routineDayName;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final double totalVolume;
  final int estimatedCalories;
  final String? notes;
  final List<WorkoutSet> sets;

  int get completedSetsCount => sets.where((s) => s.isCompleted).length;

  /// Series efectivas completadas (excluye `warmup`).
  int get workingSetsCount =>
      sets.where((s) => s.countsTowardEffectiveVolume).length;

  /// Volumen efectivo de la sesión (si hay series cargadas, excluye `warmup`).
  double get effectiveVolume {
    if (sets.isEmpty) {
      return totalVolume;
    }
    return sets.fold<double>(0, (sum, s) => sum + s.volume);
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.workoutSessionId: id,
      DatabaseTables.workoutSessionRoutineId: routineId,
      DatabaseTables.workoutSessionRoutineDayName: routineDayName,
      DatabaseTables.workoutSessionStartedAt: startedAt.toIso8601String(),
      DatabaseTables.workoutSessionEndedAt: endedAt.toIso8601String(),
      DatabaseTables.workoutSessionDurationSeconds: durationSeconds,
      DatabaseTables.workoutSessionTotalVolume: totalVolume,
      DatabaseTables.workoutSessionEstimatedCalories: estimatedCalories,
      DatabaseTables.workoutSessionNotes: notes,
    };
  }

  factory WorkoutSession.fromMap(
    Map<String, Object?> map, {
    List<WorkoutSet> sets = const <WorkoutSet>[],
  }) {
    return WorkoutSession(
      id: map[DatabaseTables.workoutSessionId] as int?,
      routineId: map[DatabaseTables.workoutSessionRoutineId] as int?,
      routineDayName:
          map[DatabaseTables.workoutSessionRoutineDayName] as String,
      startedAt: DateTime.parse(
        map[DatabaseTables.workoutSessionStartedAt] as String,
      ),
      endedAt: DateTime.parse(
        map[DatabaseTables.workoutSessionEndedAt] as String,
      ),
      durationSeconds: map[DatabaseTables.workoutSessionDurationSeconds] as int,
      totalVolume: (map[DatabaseTables.workoutSessionTotalVolume] as num)
          .toDouble(),
      estimatedCalories:
          map[DatabaseTables.workoutSessionEstimatedCalories] as int,
      notes: map[DatabaseTables.workoutSessionNotes] as String?,
      sets: sets,
    );
  }

  WorkoutSession copyWith({
    int? id,
    int? routineId,
    String? routineDayName,
    DateTime? startedAt,
    DateTime? endedAt,
    int? durationSeconds,
    double? totalVolume,
    int? estimatedCalories,
    String? notes,
    List<WorkoutSet>? sets,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      routineId: routineId ?? this.routineId,
      routineDayName: routineDayName ?? this.routineDayName,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      totalVolume: totalVolume ?? this.totalVolume,
      estimatedCalories: estimatedCalories ?? this.estimatedCalories,
      notes: notes ?? this.notes,
      sets: sets ?? this.sets,
    );
  }

  /// Estima calorías de una sesión de fuerza según duración y densidad de series.
  static int estimateStrengthCalories({
    required int durationSeconds,
    required int completedSets,
    double bodyWeightKg = 75.0,
  }) {
    if (completedSets == 0 && durationSeconds < 30) {
      return 0;
    }
    final minutes = durationSeconds / 60.0;
    // MET base de entrenamiento de fuerza moderado-vigoroso (~5.0), ajustado
    // por densidad de series para sesiones reales y registros rápidos.
    final met = completedSets >= 12 ? 5.8 : 5.0;
    final fromTime = met * 3.5 * bodyWeightKg / 200.0 * minutes;
    final fromSets = completedSets * 6.5;
    final blended = fromTime > fromSets ? fromTime : (fromTime + fromSets) / 2;
    return blended.round().clamp(1, 2500);
  }
}
