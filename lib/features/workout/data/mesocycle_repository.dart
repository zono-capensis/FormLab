import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/mesocycle.dart';

/// Repositorio offline-first para administrar mesociclos y fases de descarga.
class MesocycleRepository {
  MesocycleRepository({
    AppDatabase? database,
    List<Mesocycle>? inMemoryMesocycles,
  }) : _database = database ?? AppDatabase.instance,
       _inMemoryMesocycles = inMemoryMesocycles != null
           ? List<Mesocycle>.from(inMemoryMesocycles)
           : null;

  final AppDatabase _database;
  final List<Mesocycle>? _inMemoryMesocycles;
  int _nextMemoryId = 1;

  Future<Mesocycle?> getActiveMesocycle() async {
    if (_inMemoryMesocycles != null) {
      for (final item in _inMemoryMesocycles) {
        if (item.isActive) {
          return item;
        }
      }
      return null;
    }
    try {
      return await _database.getActiveMesocycle();
    } catch (e, st) {
      logAppError('MesocycleRepository.getActiveMesocycle', e, st);
      return null;
    }
  }

  Future<List<Mesocycle>> getMesocycles() async {
    if (_inMemoryMesocycles != null) {
      return List<Mesocycle>.unmodifiable(_inMemoryMesocycles);
    }
    try {
      return await _database.getMesocycles();
    } catch (e, st) {
      logAppError('MesocycleRepository.getMesocycles', e, st);
      return const <Mesocycle>[];
    }
  }

  /// Devuelve el mesociclo activo o, si está pausado, el más reciente.
  Future<Mesocycle?> getLatestMesocycle() async {
    final active = await getActiveMesocycle();
    if (active != null) {
      return active;
    }
    final all = await getMesocycles();
    return all.isNotEmpty ? all.first : null;
  }

  Future<int> saveMesocycle(Mesocycle mesocycle) async {
    if (_inMemoryMesocycles != null) {
      if (mesocycle.isActive) {
        for (var i = 0; i < _inMemoryMesocycles.length; i++) {
          if (_inMemoryMesocycles[i].id != mesocycle.id) {
            _inMemoryMesocycles[i] = _inMemoryMesocycles[i].copyWith(
              isActive: false,
            );
          }
        }
      }
      if (mesocycle.id == null) {
        final assignedId = _nextMemoryId++;
        _inMemoryMesocycles.insert(0, mesocycle.copyWith(id: assignedId));
        return assignedId;
      }
      final idx = _inMemoryMesocycles.indexWhere((m) => m.id == mesocycle.id);
      if (idx >= 0) {
        _inMemoryMesocycles[idx] = mesocycle;
      } else {
        _inMemoryMesocycles.insert(0, mesocycle);
      }
      return mesocycle.id!;
    }
    return _database.saveMesocycle(mesocycle);
  }

  Future<Mesocycle> advanceWeek(Mesocycle current) async {
    final nextWeek = current.currentWeek < current.totalWeeks
        ? current.currentWeek + 1
        : 1;
    final updated = current.copyWith(
      currentWeek: nextWeek,
      isActive: true,
      startDate: nextWeek == 1 ? DateTime.now() : current.startDate,
    );
    await saveMesocycle(updated);
    return updated;
  }

  Future<Mesocycle> togglePaused(Mesocycle current) async {
    final updated = current.copyWith(isActive: !current.isActive);
    await saveMesocycle(updated);
    return updated;
  }

  Future<Mesocycle> restart(Mesocycle current) async {
    final updated = current.copyWith(
      currentWeek: 1,
      isActive: true,
      startDate: DateTime.now(),
    );
    await saveMesocycle(updated);
    return updated;
  }

  Future<void> deleteMesocycle(int id) async {
    if (_inMemoryMesocycles != null) {
      _inMemoryMesocycles.removeWhere((m) => m.id == id);
      return;
    }
    await _database.deleteMesocycle(id);
  }
}
