import '../../../core/database/app_database.dart';
import '../../../core/database/models/daily_checkin.dart';
import '../../../core/logging/app_logger.dart';

/// Repositorio offline-first para check-ins diarios de sueño y readiness.
class DailyCheckinRepository {
  DailyCheckinRepository({
    AppDatabase? database,
    List<DailyCheckin>? inMemoryCheckins,
  }) : _database = database ?? AppDatabase.instance,
       _inMemoryCheckins = inMemoryCheckins != null
           ? List<DailyCheckin>.from(inMemoryCheckins)
           : null;

  final AppDatabase _database;
  final List<DailyCheckin>? _inMemoryCheckins;

  Future<DailyCheckin?> getCheckinByDate(String isoDate) async {
    if (_inMemoryCheckins != null) {
      for (final item in _inMemoryCheckins) {
        if (item.checkinDate == isoDate) {
          return item;
        }
      }
      return null;
    }
    try {
      return await _database.getCheckinByDate(isoDate);
    } catch (e, st) {
      logAppError('DailyCheckinRepository.getCheckinByDate', e, st);
      return null;
    }
  }

  Future<DailyCheckin?> getTodayCheckin({DateTime? now}) {
    final isoDate = DailyCheckin.formatIsoDate(now ?? DateTime.now());
    return getCheckinByDate(isoDate);
  }

  Future<List<DailyCheckin>> getRecentCheckins({int limit = 14}) async {
    if (_inMemoryCheckins != null) {
      final sorted = List<DailyCheckin>.from(_inMemoryCheckins)
        ..sort((a, b) => b.checkinDate.compareTo(a.checkinDate));
      return List<DailyCheckin>.unmodifiable(sorted.take(limit));
    }
    try {
      return await _database.getRecentCheckins(limit: limit);
    } catch (e, st) {
      logAppError('DailyCheckinRepository.getRecentCheckins', e, st);
      return const <DailyCheckin>[];
    }
  }

  Future<void> saveCheckin(DailyCheckin checkin) async {
    if (_inMemoryCheckins != null) {
      final idx = _inMemoryCheckins.indexWhere(
        (c) => c.checkinDate == checkin.checkinDate,
      );
      if (idx >= 0) {
        _inMemoryCheckins[idx] = checkin;
      } else {
        _inMemoryCheckins.insert(0, checkin);
      }
      return;
    }
    await _database.upsertDailyCheckin(checkin);
  }
}
