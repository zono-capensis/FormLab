import 'dart:convert';

import 'workout_session.dart';

/// Serie individual persistida en el borrador de sesión activa.
class DraftSetEntry {
  const DraftSetEntry({
    required this.setNumber,
    required this.defaultReps,
    required this.weightText,
    required this.repsText,
    this.setType = WorkoutSetType.normal,
    this.rir,
    this.isCompleted = false,
    this.completedAt,
  });

  final int setNumber;
  final int defaultReps;
  final String weightText;
  final String repsText;
  final WorkoutSetType setType;
  final int? rir;
  final bool isCompleted;
  final DateTime? completedAt;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'setNumber': setNumber,
      'defaultReps': defaultReps,
      'weightText': weightText,
      'repsText': repsText,
      'setType': setType.dbValue,
      if (rir != null) 'rir': rir,
      'isCompleted': isCompleted,
      if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
    };
  }

  factory DraftSetEntry.fromJsonMap(Map<String, dynamic> map) {
    return DraftSetEntry(
      setNumber: (map['setNumber'] as num?)?.toInt() ?? 1,
      defaultReps: (map['defaultReps'] as num?)?.toInt() ?? 10,
      weightText: (map['weightText'] as String?) ?? '',
      repsText: (map['repsText'] as String?) ?? '',
      setType: WorkoutSetType.fromDbValue(map['setType'] as String?),
      rir: (map['rir'] as num?)?.toInt(),
      isCompleted: (map['isCompleted'] as bool?) ?? false,
      completedAt: map['completedAt'] is String
          ? DateTime.tryParse(map['completedAt'] as String)
          : null,
    );
  }
}

/// Ejercicio con sus series persistido en el borrador de sesión activa.
class DraftExerciseEntry {
  const DraftExerciseEntry({
    required this.exerciseId,
    required this.displayName,
    required this.targetRepsLabel,
    required this.targetRepMin,
    required this.targetRepMax,
    required this.weightIncrementKg,
    required this.restSeconds,
    this.supersetGroupId,
    required this.sets,
  });

  final String exerciseId;
  final String displayName;
  final String targetRepsLabel;
  final int targetRepMin;
  final int targetRepMax;
  final double weightIncrementKg;
  final int restSeconds;
  final String? supersetGroupId;
  final List<DraftSetEntry> sets;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'exerciseId': exerciseId,
      'displayName': displayName,
      'targetRepsLabel': targetRepsLabel,
      'targetRepMin': targetRepMin,
      'targetRepMax': targetRepMax,
      'weightIncrementKg': weightIncrementKg,
      'restSeconds': restSeconds,
      if (supersetGroupId != null) 'supersetGroupId': supersetGroupId,
      'sets': sets.map((s) => s.toJsonMap()).toList(growable: false),
    };
  }

  factory DraftExerciseEntry.fromJsonMap(Map<String, dynamic> map) {
    final rawSets = (map['sets'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(DraftSetEntry.fromJsonMap)
        .toList(growable: false);
    return DraftExerciseEntry(
      exerciseId: (map['exerciseId'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? '',
      targetRepsLabel: (map['targetRepsLabel'] as String?) ?? '8-12',
      targetRepMin: (map['targetRepMin'] as num?)?.toInt() ?? 8,
      targetRepMax: (map['targetRepMax'] as num?)?.toInt() ?? 12,
      weightIncrementKg: (map['weightIncrementKg'] as num?)?.toDouble() ?? 2.5,
      restSeconds: (map['restSeconds'] as num?)?.toInt() ?? 90,
      supersetGroupId: map['supersetGroupId'] as String?,
      sets: rawSets,
    );
  }
}

/// Borrador persistente de una sesión activa para sobrevivir a cierres de Android
/// en segundo plano sin perder series registradas.
class ActiveWorkoutDraft {
  const ActiveWorkoutDraft({
    this.routineId,
    this.routineDayIndex,
    required this.routineDayName,
    required this.startedAt,
    required this.updatedAt,
    this.notes,
    required this.entries,
  });

  final int? routineId;
  final int? routineDayIndex;
  final String routineDayName;
  final DateTime startedAt;
  final DateTime updatedAt;
  final String? notes;
  final List<DraftExerciseEntry> entries;

  int get completedSetsCount => entries.fold<int>(
        0,
        (sum, entry) => sum + entry.sets.where((s) => s.isCompleted).length,
      );

  int get totalSetsCount => entries.fold<int>(
        0,
        (sum, entry) => sum + entry.sets.length,
      );

  String encodePayload() {
    return jsonEncode(<String, Object?>{
      if (routineDayIndex != null) 'routineDayIndex': routineDayIndex,
      'entries': entries.map((e) => e.toJsonMap()).toList(growable: false),
    });
  }

  static ({int? routineDayIndex, List<DraftExerciseEntry> entries})
      decodePayload(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      return (routineDayIndex: null, entries: const <DraftExerciseEntry>[]);
    }
    final rawEntries = (decoded['entries'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(DraftExerciseEntry.fromJsonMap)
        .toList(growable: false);
    return (
      routineDayIndex: (decoded['routineDayIndex'] as num?)?.toInt(),
      entries: rawEntries,
    );
  }
}
