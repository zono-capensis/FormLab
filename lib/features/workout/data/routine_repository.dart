import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/exercise.dart';
import '../domain/routine.dart';

/// Repositorio offline-first para persistir y consultar rutinas en SQLite.
class RoutineRepository {
  RoutineRepository({AppDatabase? database, List<Routine>? inMemoryRoutines})
    : _database = database ?? AppDatabase.instance,
      _inMemoryRoutines = inMemoryRoutines != null
          ? List<Routine>.from(inMemoryRoutines)
          : null;

  final AppDatabase _database;
  final List<Routine>? _inMemoryRoutines;
  int _nextMemoryId = 1;

  Future<List<Routine>> getRoutines() async {
    if (_inMemoryRoutines != null) {
      return List<Routine>.unmodifiable(_inMemoryRoutines);
    }
    try {
      return await _database.getRoutines();
    } catch (e, st) {
      logAppError('RoutineRepository.getRoutines', e, st);
      return const <Routine>[];
    }
  }

  Future<Routine?> getRoutineById(int id) async {
    if (_inMemoryRoutines != null) {
      for (final routine in _inMemoryRoutines) {
        if (routine.id == id) {
          return routine;
        }
      }
      return null;
    }
    try {
      return await _database.getRoutineById(id);
    } catch (e, st) {
      logAppError('RoutineRepository.getRoutineById', e, st);
      return null;
    }
  }

  Future<int> saveRoutine(Routine routine) async {
    if (_inMemoryRoutines != null) {
      if (routine.id == null) {
        final assignedId = _nextMemoryId++;
        _inMemoryRoutines.insert(0, routine.copyWith(id: assignedId));
        return assignedId;
      }
      final idx = _inMemoryRoutines.indexWhere((r) => r.id == routine.id);
      if (idx >= 0) {
        _inMemoryRoutines[idx] = routine;
      } else {
        _inMemoryRoutines.insert(0, routine);
      }
      return routine.id!;
    }
    return _database.saveRoutine(routine);
  }

  Future<void> renameRoutine(int id, String newName) async {
    if (_inMemoryRoutines != null) {
      final idx = _inMemoryRoutines.indexWhere((r) => r.id == id);
      if (idx >= 0) {
        _inMemoryRoutines[idx] = _inMemoryRoutines[idx].copyWith(
          name: newName.trim(),
        );
      }
      return;
    }
    await _database.renameRoutine(id, newName);
  }

  Future<void> deleteRoutine(int id) async {
    if (_inMemoryRoutines != null) {
      _inMemoryRoutines.removeWhere((r) => r.id == id);
      return;
    }
    await _database.deleteRoutine(id);
  }

  Future<void> replaceRoutineExercise({
    required int routineId,
    required int dayIndex,
    required String oldExerciseId,
    required Exercise newExercise,
  }) async {
    if (_inMemoryRoutines != null) {
      final idx = _inMemoryRoutines.indexWhere((r) => r.id == routineId);
      if (idx < 0) {
        return;
      }
      final routine = _inMemoryRoutines[idx];
      final updatedDays = routine.days
          .map((day) {
            if (day.dayIndex != dayIndex) {
              return day;
            }
            final updatedItems = day.exercises
                .map((item) {
                  if (item.exerciseId != oldExerciseId) {
                    return item;
                  }
                  return item.copyWith(
                    exerciseId: newExercise.id,
                    exercise: newExercise,
                  );
                })
                .toList(growable: false);
            return day.copyWith(exercises: updatedItems);
          })
          .toList(growable: false);
      _inMemoryRoutines[idx] = routine.copyWith(days: updatedDays);
      return;
    }
    await _database.replaceRoutineExercise(
      routineId: routineId,
      dayIndex: dayIndex,
      oldExerciseId: oldExerciseId,
      newExerciseId: newExercise.id,
    );
  }

  Future<void> appendRoutineExercise({
    required int routineId,
    required int dayIndex,
    required String dayName,
    required Exercise exercise,
    int targetSets = 3,
    String targetReps = '12-15',
    int restSeconds = 60,
  }) async {
    if (_inMemoryRoutines != null) {
      final idx = _inMemoryRoutines.indexWhere((r) => r.id == routineId);
      if (idx < 0) {
        return;
      }
      final routine = _inMemoryRoutines[idx];
      final updatedDays = routine.days
          .map((day) {
            if (day.dayIndex != dayIndex) {
              return day;
            }
            final updatedItems = <RoutineExercise>[
              ...day.exercises,
              RoutineExercise(
                routineId: routineId,
                dayIndex: dayIndex,
                dayName: dayName,
                exerciseId: exercise.id,
                orderIndex: day.exercises.length,
                targetSets: targetSets,
                targetReps: targetReps,
                restSeconds: restSeconds,
                exercise: exercise,
              ),
            ];
            return day.copyWith(exercises: updatedItems);
          })
          .toList(growable: false);
      _inMemoryRoutines[idx] = routine.copyWith(days: updatedDays);
      return;
    }
    await _database.appendRoutineExercise(
      routineId: routineId,
      dayIndex: dayIndex,
      dayName: dayName,
      exerciseId: exercise.id,
      targetSets: targetSets,
      targetReps: targetReps,
      restSeconds: restSeconds,
    );
  }
}
