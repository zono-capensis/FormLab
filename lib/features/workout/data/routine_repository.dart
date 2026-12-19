import '../../../core/database/app_database.dart';
import '../domain/routine.dart';

/// Repositorio offline-first para persistir y consultar rutinas en SQLite.
class RoutineRepository {
  RoutineRepository({
    AppDatabase? database,
    List<Routine>? inMemoryRoutines,
  }) : _database = database ?? AppDatabase.instance,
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
    } catch (_) {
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
    } catch (_) {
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
}
