import '../../../core/database/app_database.dart';
import '../../../core/database/database_tables.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/mobility_routine.dart';
import 'mobility_seed.dart';

/// Configuración local del recordatorio diario opcional de movilidad postural.
class MobilityReminderConfig {
  const MobilityReminderConfig({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final bool enabled;
  final int hour;
  final int minute;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  MobilityReminderConfig copyWith({
    bool? enabled,
    int? hour,
    int? minute,
  }) {
    return MobilityReminderConfig(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}

/// Repositorio offline-first para micro-rutinas de movilidad, logs y recordatorio.
class MobilityRepository {
  MobilityRepository({
    AppDatabase? database,
    this._fallbackRoutines,
    List<MobilityLog>? inMemoryLogs,
    this._inMemoryReminder,
  }) : _database = database ?? AppDatabase.instance,
       _inMemoryLogs = inMemoryLogs != null
           ? List<MobilityLog>.from(inMemoryLogs)
           : null;

  final AppDatabase _database;
  final List<MobilityRoutine>? _fallbackRoutines;
  final List<MobilityLog>? _inMemoryLogs;
  MobilityReminderConfig? _inMemoryReminder;
  int _nextMemoryLogId = 1;

  Future<List<MobilityRoutine>> getRoutines({
    MobilityCategory? category,
  }) async {
    if (_fallbackRoutines != null) {
      if (category == null) {
        return List<MobilityRoutine>.unmodifiable(_fallbackRoutines);
      }
      return _fallbackRoutines
          .where((r) => r.category == category)
          .toList(growable: false);
    }
    try {
      return await _database.getMobilityRoutines(category: category);
    } catch (e, st) {
      logAppError('MobilityRepository.getRoutines', e, st);
      if (category == null) {
        return initialMobilitySeed;
      }
      return initialMobilitySeed
          .where((r) => r.category == category)
          .toList(growable: false);
    }
  }

  Future<int> saveLog(MobilityLog log) async {
    if (_inMemoryLogs != null) {
      final assignedId = _nextMemoryLogId++;
      _inMemoryLogs.insert(
        0,
        MobilityLog(
          id: assignedId,
          routineId: log.routineId,
          durationSeconds: log.durationSeconds,
          completedAt: log.completedAt,
        ),
      );
      return assignedId;
    }
    return _database.saveMobilityLog(log);
  }

  Future<List<MobilityLog>> getRecentLogs({int limit = 20}) async {
    if (_inMemoryLogs != null) {
      return List<MobilityLog>.unmodifiable(_inMemoryLogs.take(limit));
    }
    try {
      return await _database.getRecentMobilityLogs(limit: limit);
    } catch (e, st) {
      logAppError('MobilityRepository.getRecentLogs', e, st);
      return const <MobilityLog>[];
    }
  }

  Future<MobilityReminderConfig> getReminderConfig() async {
    if (_inMemoryReminder != null) {
      return _inMemoryReminder!;
    }
    try {
      final enabledRaw = await _database.getPreference(
        PreferenceKeys.mobilityReminderEnabled,
      );
      final timeRaw = await _database.getPreference(
        PreferenceKeys.mobilityReminderTime,
      );
      var hour = 16;
      var minute = 0;
      if (timeRaw != null && timeRaw.contains(':')) {
        final parts = timeRaw.split(':');
        hour = int.tryParse(parts[0]) ?? 16;
        minute = int.tryParse(parts[1]) ?? 0;
      }
      return MobilityReminderConfig(
        enabled: enabledRaw == 'true',
        hour: hour.clamp(0, 23),
        minute: minute.clamp(0, 59),
      );
    } catch (e, st) {
      logAppError('MobilityRepository.getReminderConfig', e, st);
      return const MobilityReminderConfig(
        enabled: false,
        hour: 16,
        minute: 0,
      );
    }
  }

  Future<void> saveReminderConfig(MobilityReminderConfig config) async {
    if (_inMemoryReminder != null) {
      _inMemoryReminder = config;
      return;
    }
    try {
      await _database.setPreference(
        PreferenceKeys.mobilityReminderEnabled,
        config.enabled ? 'true' : 'false',
      );
      await _database.setPreference(
        PreferenceKeys.mobilityReminderTime,
        config.formattedTime,
      );
    } catch (e, st) {
      logAppError('MobilityRepository.saveReminderConfig', e, st);
    }
  }
}
