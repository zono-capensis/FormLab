import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/cardio_session.dart';

/// Repositorio offline-first para sesiones de cardio y caminadora.
class CardioRepository {
  CardioRepository({
    AppDatabase? database,
    List<CardioSession>? inMemorySessions,
  }) : _database = database ?? AppDatabase.instance,
       _inMemorySessions = inMemorySessions != null
           ? List<CardioSession>.from(inMemorySessions)
           : null;

  final AppDatabase _database;
  final List<CardioSession>? _inMemorySessions;
  int _nextMemoryId = 1;

  Future<int> saveCardioSession(CardioSession session) async {
    if (_inMemorySessions != null) {
      final assignedId = _nextMemoryId++;
      _inMemorySessions.insert(0, session.copyWith(id: assignedId));
      return assignedId;
    }
    return _database.saveCardioSession(session);
  }

  Future<List<CardioSession>> getRecentCardioSessions({int limit = 20}) async {
    if (_inMemorySessions != null) {
      return List<CardioSession>.unmodifiable(
        _inMemorySessions.take(limit),
      );
    }
    try {
      return await _database.getRecentCardioSessions(limit: limit);
    } catch (e, st) {
      logAppError('CardioRepository.getRecentCardioSessions', e, st);
      return const <CardioSession>[];
    }
  }

  Future<void> deleteCardioSession(int id) async {
    if (_inMemorySessions != null) {
      _inMemorySessions.removeWhere((item) => item.id == id);
      return;
    }
    await _database.deleteCardioSession(id);
  }
}
