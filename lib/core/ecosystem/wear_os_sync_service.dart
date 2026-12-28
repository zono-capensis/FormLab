import 'dart:async';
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

/// Acción entrante enviada desde el reloj Wear OS hacia la app del teléfono.
enum WearWatchAction {
  completeSet('complete_set'),
  nextExercise('next_exercise'),
  finishSession('finish_session'),
  syncState('sync_state');

  const WearWatchAction(this.wireValue);

  final String wireValue;

  static WearWatchAction fromWire(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'complete_set' => WearWatchAction.completeSet,
      'next_exercise' => WearWatchAction.nextExercise,
      'finish_session' => WearWatchAction.finishSession,
      _ => WearWatchAction.syncState,
    };
  }
}

/// Evento normalizado recibido desde el reloj Wear OS a través del Data Layer API.
class WearWatchEvent {
  const WearWatchEvent({
    required this.action,
    required this.path,
    this.completedSet,
    this.payload,
    this.rawPayload = '',
  });

  final WearWatchAction action;
  final String path;
  final WearCompletedSetEvent? completedSet;
  final WearSyncPayload? payload;
  final String rawPayload;
}

/// Servicio puente en la app del teléfono para sincronizar con el reloj Wear OS
/// mediante `MethodChannel` (respaldado en nativo por Wear Data Layer API).
class WearOsSyncService {
  WearOsSyncService({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.zonocapensis.formlab/wear_sync';
  static const String pathActiveWorkout = '/formlab/active_workout';
  static const String pathWatchEvent = '/formlab/watch_event';
  static const String pathCompletedSet = '/formlab/completed_set';

  final MethodChannel _channel;
  final StreamController<WearWatchEvent> _watchEventsController =
      StreamController<WearWatchEvent>.broadcast();
  bool _isListening = false;

  /// Flujo de eventos entrantes desde el reloj (`+1 serie`, `siguiente`, `finalizar`).
  Stream<WearWatchEvent> get watchEvents => _watchEventsController.stream;

  /// Registra el listener del `MethodChannel` y drena eventos pendientes recibidos en segundo plano.
  Future<void> startListening() async {
    if (_isListening) {
      return;
    }
    _isListening = true;
    _channel.setMethodCallHandler(_handleNativeCall);
    await _drainPendingEvents();
  }

  /// Libera el listener del canal (no cierra el singleton si se reutiliza).
  void stopListening() {
    if (!_isListening) {
      return;
    }
    _isListening = false;
    _channel.setMethodCallHandler(null);
  }

  void dispose() {
    stopListening();
    if (!_watchEventsController.isClosed) {
      _watchEventsController.close();
    }
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onWatchMessage') {
      return;
    }
    final args = call.arguments;
    if (args is Map) {
      final path = (args['path'] as String?) ?? pathWatchEvent;
      final rawPayload = (args['payload'] as String?) ?? '';
      final event = parseWatchEvent(path: path, rawJson: rawPayload);
      if (event != null && !_watchEventsController.isClosed) {
        _watchEventsController.add(event);
      }
    }
  }

  Future<void> _drainPendingEvents() async {
    try {
      final pending = await _channel.invokeMethod<List<dynamic>>(
        'getPendingWatchEvents',
      );
      if (pending == null || pending.isEmpty) {
        return;
      }
      for (final item in pending) {
        if (item is Map) {
          final path = (item['path'] as String?) ?? pathWatchEvent;
          final rawPayload = (item['payload'] as String?) ?? '';
          final event = parseWatchEvent(path: path, rawJson: rawPayload);
          if (event != null && !_watchEventsController.isClosed) {
            _watchEventsController.add(event);
          }
        }
      }
    } on MissingPluginException {
      // Entorno sin puente nativo (tests o emulador sin Wear OS).
    } catch (e, st) {
      logAppError('WearOsSyncService._drainPendingEvents', e, st);
    }
  }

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

  /// Parsea cualquier mensaje entrante del reloj (`/formlab/watch_event` o `/formlab/completed_set`).
  WearWatchEvent? parseWatchEvent({
    required String path,
    required String rawJson,
  }) {
    if (rawJson.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      if (path == pathCompletedSet) {
        final completed = WearCompletedSetEvent.fromJsonMap(decoded);
        return WearWatchEvent(
          action: WearWatchAction.completeSet,
          path: path,
          completedSet: completed,
          rawPayload: rawJson,
        );
      }

      final action = WearWatchAction.fromWire(decoded['action'] as String?);
      WearCompletedSetEvent? completedSet;
      if (decoded['completedSet'] is Map<String, dynamic>) {
        completedSet = WearCompletedSetEvent.fromJsonMap(
          decoded['completedSet'] as Map<String, dynamic>,
        );
      }
      WearSyncPayload? syncPayload;
      if (decoded['state'] is Map<String, dynamic>) {
        syncPayload = WearSyncPayload.fromJsonMap(
          decoded['state'] as Map<String, dynamic>,
        );
      } else if (decoded.containsKey('exercises') &&
          decoded.containsKey('sessionTitle')) {
        syncPayload = WearSyncPayload.fromJsonMap(decoded);
      }

      return WearWatchEvent(
        action: action,
        path: path,
        completedSet: completedSet,
        payload: syncPayload,
        rawPayload: rawJson,
      );
    } catch (e, st) {
      logAppError('WearOsSyncService.parseWatchEvent', e, st);
      return null;
    }
  }
}
