import '../../../core/database/database_tables.dart';

/// Categorías de micro-rutinas de movilidad postural y calentamiento.
enum MobilityCategory {
  neckBack('cuello_espalda', 'Cuello y espalda'),
  hips('caderas', 'Caderas'),
  wrists('munecas', 'Muñecas'),
  warmup('calentamiento', 'Calentamiento'),
  cooldown('enfriamiento', 'Enfriamiento');

  const MobilityCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MobilityCategory fromDbValue(String value) {
    return MobilityCategory.values.firstWhere(
      (cat) => cat.dbValue == value,
      orElse: () => MobilityCategory.neckBack,
    );
  }
}

/// Paso guiado dentro de una micro-rutina de movilidad.
class MobilityStep {
  const MobilityStep({
    this.id,
    required this.routineId,
    required this.orderIndex,
    required this.title,
    required this.instruction,
    required this.durationSeconds,
    this.sideAware = false,
  });

  final int? id;
  final String routineId;
  final int orderIndex;
  final String title;
  final String instruction;
  final int durationSeconds;

  /// Indica si el paso se reparte entre lado izquierdo y derecho.
  final bool sideAware;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.mobilityStepId: id,
      DatabaseTables.mobilityStepRoutineId: routineId,
      DatabaseTables.mobilityStepOrderIndex: orderIndex,
      DatabaseTables.mobilityStepTitle: title,
      DatabaseTables.mobilityStepInstruction: instruction,
      DatabaseTables.mobilityStepDurationSeconds: durationSeconds,
      DatabaseTables.mobilityStepSideAware: sideAware ? 1 : 0,
    };
  }

  factory MobilityStep.fromMap(Map<String, Object?> map) {
    return MobilityStep(
      id: map[DatabaseTables.mobilityStepId] as int?,
      routineId: map[DatabaseTables.mobilityStepRoutineId] as String,
      orderIndex: map[DatabaseTables.mobilityStepOrderIndex] as int,
      title: map[DatabaseTables.mobilityStepTitle] as String,
      instruction: map[DatabaseTables.mobilityStepInstruction] as String,
      durationSeconds: map[DatabaseTables.mobilityStepDurationSeconds] as int,
      sideAware: (map[DatabaseTables.mobilityStepSideAware] as int) == 1,
    );
  }
}

/// Micro-rutina postural o articular guiada paso a paso.
class MobilityRoutine {
  const MobilityRoutine({
    required this.id,
    required this.name,
    required this.category,
    required this.estimatedMinutes,
    required this.description,
    this.steps = const <MobilityStep>[],
  });

  final String id;
  final String name;
  final MobilityCategory category;
  final int estimatedMinutes;
  final String description;
  final List<MobilityStep> steps;

  int get totalDurationSeconds => steps.fold<int>(
        0,
        (sum, step) => sum + step.durationSeconds,
      );

  Map<String, Object?> toMap() {
    return <String, Object?>{
      DatabaseTables.mobilityRoutineId: id,
      DatabaseTables.mobilityRoutineName: name,
      DatabaseTables.mobilityRoutineCategory: category.dbValue,
      DatabaseTables.mobilityRoutineEstimatedMinutes: estimatedMinutes,
      DatabaseTables.mobilityRoutineDescription: description,
    };
  }

  factory MobilityRoutine.fromMap(
    Map<String, Object?> map, {
    List<MobilityStep> steps = const <MobilityStep>[],
  }) {
    return MobilityRoutine(
      id: map[DatabaseTables.mobilityRoutineId] as String,
      name: map[DatabaseTables.mobilityRoutineName] as String,
      category: MobilityCategory.fromDbValue(
        map[DatabaseTables.mobilityRoutineCategory] as String,
      ),
      estimatedMinutes:
          map[DatabaseTables.mobilityRoutineEstimatedMinutes] as int,
      description: map[DatabaseTables.mobilityRoutineDescription] as String,
      steps: steps,
    );
  }
}

/// Registro histórico de una micro-rutina de movilidad completada.
class MobilityLog {
  const MobilityLog({
    this.id,
    required this.routineId,
    required this.durationSeconds,
    required this.completedAt,
  });

  final int? id;
  final String routineId;
  final int durationSeconds;
  final DateTime completedAt;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.mobilityLogId: id,
      DatabaseTables.mobilityLogRoutineId: routineId,
      DatabaseTables.mobilityLogDurationSeconds: durationSeconds,
      DatabaseTables.mobilityLogCompletedAt: completedAt.toIso8601String(),
    };
  }

  factory MobilityLog.fromMap(Map<String, Object?> map) {
    return MobilityLog(
      id: map[DatabaseTables.mobilityLogId] as int?,
      routineId: map[DatabaseTables.mobilityLogRoutineId] as String,
      durationSeconds: map[DatabaseTables.mobilityLogDurationSeconds] as int,
      completedAt:
          DateTime.parse(map[DatabaseTables.mobilityLogCompletedAt] as String),
    );
  }
}
