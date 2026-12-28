import 'dart:convert';

import 'package:flutter/services.dart';

import '../logging/app_logger.dart';

/// Ejercicio compacto enviado al reloj Wear OS.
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

/// Contrato JSON ligero de sincronización entre el teléfono FormLab y `wear_os/`.
class WearSyncPayload {
  const WearSyncPayload({
    required this.sessionTitle,
    required this.currentExerciseIndex,
    required this.exercises,
    required this.updatedAt,
    this.isFinished = false,
  });

  static const String sourceApp = 'formlab';
  static const int currentSchemaVersion = 1;

  final String sessionTitle;
  final int currentExerciseIndex;
  final List<WearExerciseItem> exercises;
  final DateTime updatedAt;
  final bool isFinished;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'source': sourceApp,
      'schemaVersion': currentSchemaVersion,
      'sessionTitle': sessionTitle,
      'currentExerciseIndex': currentExerciseIndex,
      'isFinished': isFinished,
      'updatedAt': updatedAt.toIso8601String(),
      'exercises':
          exercises.map((e) => e.toJsonMap()).toList(growable: false),
    };
  }

  String toJsonString() => jsonEncode(toJsonMap());

  factory WearSyncPayload.fromJsonMap(Map<String, dynamic> map) {
    final rawExercises = (map['exercises'] as List<dynamic>? ?? const <dynamic>[])
        .cast<Map<String, dynamic>>();
    return WearSyncPayload(
      sessionTitle: map['sessionTitle'] as String,
      currentExerciseIndex: (map['currentExerciseIndex'] as num).toInt(),
      isFinished: (map['isFinished'] as bool?) ?? false,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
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

/// Evento devuelto por el reloj Wear OS cuando el usuario completa una serie (+1).
class WearCompletedSetEvent {
  const WearCompletedSetEvent({
    required this.exerciseId,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    required this.completedAt,
  });

  final String exerciseId;
  final int setNumber;
  final double weightKg;
  final int reps;
  final DateTime completedAt;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'exerciseId': exerciseId,
      'setNumber': setNumber,
      'weightKg': weightKg,
      'reps': reps,
      'completedAt': completedAt.toIso8601String(),
    };
  }

  factory WearCompletedSetEvent.fromJsonMap(Map<String, dynamic> map) {
    return WearCompletedSetEvent(
      exerciseId: map['exerciseId'] as String,
      setNumber: (map['setNumber'] as num).toInt(),
      weightKg: (map['weightKg'] as num).toDouble(),
      reps: (map['reps'] as num).toInt(),
      completedAt: DateTime.parse(map['completedAt'] as String),
    );
  }
}

/// Servicio puente en la app del teléfono para sincronizar con el reloj Wear OS
/// mediante `MethodChannel` (respaldado en nativo por Wear Data Layer API).
class WearOsSyncService {
  WearOsSyncService({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.zonocapensis.formlab/wear_sync';

  final MethodChannel _channel;

  /// Verifica si hay un reloj Wear OS conectado al Data Layer API.
  Future<bool> isWatchConnected() async {
    try {
      final result = await _channel.invokeMethod<bool>('isWatchConnected');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      logAppError('WearOsSyncService.isWatchConnected', e, st);
      return false;
    }
  }

  /// Envía la sesión activa ([WearSyncPayload]) al reloj Wear OS.
  Future<bool> sendActiveWorkout(WearSyncPayload payload) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'sendActiveWorkout',
        <String, Object?>{'payload': payload.toJsonString()},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      logAppError('WearOsSyncService.sendActiveWorkout', e, st);
      return false;
    }
  }

  /// Parsea un evento de serie completada recibido desde el reloj Wear OS.
  WearCompletedSetEvent? parseCompletedSetEvent(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        return WearCompletedSetEvent.fromJsonMap(decoded);
      }
      return null;
    } catch (e, st) {
      logAppError('WearOsSyncService.parseCompletedSetEvent', e, st);
      return null;
    }
  }
}
