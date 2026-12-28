import 'dart:convert';

class WearExerciseItem {
  const WearExerciseItem({
    required this.exerciseId,
    required this.name,
    required this.targetSets,
    required this.completedSets,
    required this.targetReps,
    required this.weightKg,
    required this.restSeconds,
  });

  final String exerciseId;
  final String name;
  final int targetSets;
  final int completedSets;
  final String targetReps;
  final double weightKg;
  final int restSeconds;

  WearExerciseItem copyWith({int? completedSets}) {
    return WearExerciseItem(
      exerciseId: exerciseId,
      name: name,
      targetSets: targetSets,
      completedSets: completedSets ?? this.completedSets,
      targetReps: targetReps,
      weightKg: weightKg,
      restSeconds: restSeconds,
    );
  }

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'exerciseId': exerciseId,
      'name': name,
      'targetSets': targetSets,
      'completedSets': completedSets,
      'targetReps': targetReps,
      'weightKg': weightKg,
      'restSeconds': restSeconds,
    };
  }

  factory WearExerciseItem.fromJsonMap(Map<String, dynamic> map) {
    return WearExerciseItem(
      exerciseId: map['exerciseId'] as String,
      name: map['name'] as String,
      targetSets: (map['targetSets'] as num).toInt(),
      completedSets: (map['completedSets'] as num).toInt(),
      targetReps: map['targetReps'] as String,
      weightKg: (map['weightKg'] as num).toDouble(),
      restSeconds: (map['restSeconds'] as num).toInt(),
    );
  }
}

class WearSyncPayload {
  const WearSyncPayload({
    required this.sessionTitle,
    required this.currentExerciseIndex,
    required this.exercises,
    required this.updatedAt,
    this.isFinished = false,
  });

  final String sessionTitle;
  final int currentExerciseIndex;
  final List<WearExerciseItem> exercises;
  final DateTime updatedAt;
  final bool isFinished;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'source': 'formlab',
      'schemaVersion': 1,
      'sessionTitle': sessionTitle,
      'currentExerciseIndex': currentExerciseIndex,
      'isFinished': isFinished,
      'updatedAt': updatedAt.toIso8601String(),
      'exercises': exercises.map((e) => e.toJsonMap()).toList(growable: false),
    };
  }

  String toJsonString() => jsonEncode(toJsonMap());

  factory WearSyncPayload.fromJsonMap(Map<String, dynamic> map) {
    final rawExercises =
        (map['exercises'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
    return WearSyncPayload(
      sessionTitle: (map['sessionTitle'] as String?) ?? 'FormLab Watch',
      currentExerciseIndex: (map['currentExerciseIndex'] as num?)?.toInt() ?? 0,
      isFinished: (map['isFinished'] as bool?) ?? false,
      updatedAt:
          DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      exercises: rawExercises
          .map(WearExerciseItem.fromJsonMap)
          .toList(growable: false),
    );
  }

  factory WearSyncPayload.fromJsonString(String raw) {
    return WearSyncPayload.fromJsonMap(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }
}
