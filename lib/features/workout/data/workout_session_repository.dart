import 'dart:async';

import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widget/home_widget_sync_service.dart';
import '../domain/active_workout_draft.dart';
import '../domain/workout_session.dart';

/// Repositorio offline-first para sesiones activas, borradores persistentes
/// y consulta de historial fantasma.
class WorkoutSessionRepository {
  WorkoutSessionRepository({
    AppDatabase? database,
    List<WorkoutSession>? inMemorySessions,
    ActiveWorkoutDraft? inMemoryDraft,
    bool useInMemoryDraftStore = false,
  }) : _database = database ?? AppDatabase.instance,
       _inMemorySessions = inMemorySessions != null
           ? List<WorkoutSession>.from(inMemorySessions)
           : null,
       _useInMemoryDraftStore =
           useInMemoryDraftStore ||
           inMemorySessions != null ||
           inMemoryDraft != null,
       _inMemoryDraft = inMemoryDraft;

  final AppDatabase _database;
  final List<WorkoutSession>? _inMemorySessions;
  final bool _useInMemoryDraftStore;
  ActiveWorkoutDraft? _inMemoryDraft;
  int _nextMemoryId = 1;

  Future<void> saveActiveDraft(ActiveWorkoutDraft draft) async {
    if (_useInMemoryDraftStore) {
      _inMemoryDraft = draft;
      return;
    }
    try {
      await _database.saveActiveWorkoutDraft(draft);
    } catch (e, st) {
      logAppError('WorkoutSessionRepository.saveActiveDraft', e, st);
    }
  }

  Future<ActiveWorkoutDraft?> getActiveDraft() async {
    if (_useInMemoryDraftStore) {
      return _inMemoryDraft;
    }
    try {
      return await _database.getActiveWorkoutDraft();
    } catch (e, st) {
      logAppError('WorkoutSessionRepository.getActiveDraft', e, st);
      return null;
    }
  }

  Future<void> clearActiveDraft() async {
    if (_useInMemoryDraftStore) {
      _inMemoryDraft = null;
      return;
    }
    try {
      await _database.clearActiveWorkoutDraft();
    } catch (e, st) {
      logAppError('WorkoutSessionRepository.clearActiveDraft', e, st);
    }
  }

  Future<int> saveSession(WorkoutSession session, List<WorkoutSet> sets) async {
    if (_inMemorySessions != null) {
      final assignedId = _nextMemoryId++;
      final assignedSets = sets
          .map((s) => s.copyWith(sessionId: assignedId))
          .toList(growable: false);
      _inMemorySessions.insert(
        0,
        session.copyWith(id: assignedId, sets: assignedSets),
      );
      return assignedId;
    }
    final id = await _database.saveWorkoutSession(session, sets);
    unawaited(
      HomeWidgetSyncService.instance.syncFromLocalData(database: _database),
    );
    return id;
  }

  Future<List<WorkoutSession>> getRecentSessions({int limit = 20}) async {
    if (_inMemorySessions != null) {
      return List<WorkoutSession>.unmodifiable(_inMemorySessions.take(limit));
    }
    try {
      return await _database.getRecentWorkoutSessions(limit: limit);
    } catch (e, st) {
      logAppError('WorkoutSessionRepository.getRecentSessions', e, st);
      return const <WorkoutSession>[];
    }
  }

  Future<List<WorkoutSet>> getLastCompletedSetsForExercise(
    String exerciseId,
  ) async {
    if (_inMemorySessions != null) {
      for (final session in _inMemorySessions) {
        final matched =
            session.sets
                .where((s) => s.exerciseId == exerciseId && s.isCompleted)
                .toList()
              ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
        if (matched.isNotEmpty) {
          return List<WorkoutSet>.unmodifiable(matched);
        }
      }
      return const <WorkoutSet>[];
    }
    try {
      return await _database.getLastCompletedSetsForExercise(exerciseId);
    } catch (e, st) {
      logAppError(
        'WorkoutSessionRepository.getLastCompletedSetsForExercise',
        e,
        st,
      );
      return const <WorkoutSet>[];
    }
  }

  Future<Map<String, List<WorkoutSet>>> getLastCompletedSetsForExercises(
    Iterable<String> exerciseIds,
  ) async {
    final result = <String, List<WorkoutSet>>{};
    for (final id in exerciseIds.toSet()) {
      result[id] = await getLastCompletedSetsForExercise(id);
    }
    return result;
  }

  /// Devuelve las últimas [limit] sesiones completadas de un ejercicio (más reciente primero).
  Future<List<List<WorkoutSet>>> getRecentCompletedSessionsForExercise(
    String exerciseId, {
    int limit = 3,
  }) async {
    if (_inMemorySessions != null) {
      final result = <List<WorkoutSet>>[];
      for (final session in _inMemorySessions) {
        final matched =
            session.sets
                .where((s) => s.exerciseId == exerciseId && s.isCompleted)
                .toList()
              ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
        if (matched.isNotEmpty) {
          result.add(List<WorkoutSet>.unmodifiable(matched));
          if (result.length >= limit) {
            break;
          }
        }
      }
      return List<List<WorkoutSet>>.unmodifiable(result);
    }
    try {
      return await _database.getRecentCompletedSessionsForExercise(
        exerciseId,
        limit: limit,
      );
    } catch (e, st) {
      logAppError(
        'WorkoutSessionRepository.getRecentCompletedSessionsForExercise',
        e,
        st,
      );
      return const <List<WorkoutSet>>[];
    }
  }

  Future<Map<String, List<List<WorkoutSet>>>>
  getRecentCompletedSessionsForExercises(
    Iterable<String> exerciseIds, {
    int limit = 3,
  }) async {
    final result = <String, List<List<WorkoutSet>>>{};
    for (final id in exerciseIds.toSet()) {
      result[id] = await getRecentCompletedSessionsForExercise(
        id,
        limit: limit,
      );
    }
    return result;
  }
}
