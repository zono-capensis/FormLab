import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../logging/app_logger.dart';
import '../units/weight_unit_formatter.dart';

/// Preferencias de entrenamiento persistidas en `user_preferences` (SQLite).
class TrainingPreferences {
  const TrainingPreferences({
    this.weightUnit = WeightUnit.kg,
    this.keepScreenAwake = true,
    this.restTimerNotificationsEnabled = true,
  });

  final WeightUnit weightUnit;
  final bool keepScreenAwake;
  final bool restTimerNotificationsEnabled;

  TrainingPreferences copyWith({
    WeightUnit? weightUnit,
    bool? keepScreenAwake,
    bool? restTimerNotificationsEnabled,
  }) {
    return TrainingPreferences(
      weightUnit: weightUnit ?? this.weightUnit,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      restTimerNotificationsEnabled:
          restTimerNotificationsEnabled ?? this.restTimerNotificationsEnabled,
    );
  }
}

/// Repositorio y notificador reactivo de preferencias de entrenamiento
/// (`weight_unit`, wakelock durante sesión y notificaciones de descanso).
class TrainingPreferencesRepository {
  TrainingPreferencesRepository({
    AppDatabase? database,
    this._inMemoryPreferences,
  }) : _database = database ?? AppDatabase.instance;

  /// Notificador compartido para que las vistas reactivas actualicen `kg / lb` al vuelo.
  static final ValueNotifier<WeightUnit> weightUnitNotifier =
      ValueNotifier<WeightUnit>(WeightUnit.kg);

  final AppDatabase _database;
  TrainingPreferences? _inMemoryPreferences;

  Future<TrainingPreferences> loadPreferences() async {
    if (_inMemoryPreferences != null) {
      return _inMemoryPreferences!;
    }
    try {
      final results = await Future.wait<String?>(<Future<String?>>[
        _database.getPreference(PreferenceKeys.weightUnit),
        _database.getPreference(PreferenceKeys.keepScreenAwakeWorkout),
        _database.getPreference(PreferenceKeys.restTimerNotificationsEnabled),
      ]);
      final unit = WeightUnit.fromStorage(results[0]);
      final keepAwake = results[1] == null ? true : results[1] == 'true';
      final restNotif = results[2] == null ? true : results[2] == 'true';
      weightUnitNotifier.value = unit;
      return TrainingPreferences(
        weightUnit: unit,
        keepScreenAwake: keepAwake,
        restTimerNotificationsEnabled: restNotif,
      );
    } catch (e, st) {
      logAppError('TrainingPreferencesRepository.loadPreferences', e, st);
      return const TrainingPreferences();
    }
  }

  Future<void> setWeightUnit(WeightUnit unit) async {
    weightUnitNotifier.value = unit;
    if (_inMemoryPreferences != null) {
      _inMemoryPreferences = _inMemoryPreferences!.copyWith(weightUnit: unit);
      return;
    }
    try {
      await _database.setPreference(
        PreferenceKeys.weightUnit,
        unit.storageValue,
      );
    } catch (e, st) {
      logAppError('TrainingPreferencesRepository.setWeightUnit', e, st);
    }
  }

  Future<void> setKeepScreenAwake(bool enabled) async {
    if (_inMemoryPreferences != null) {
      _inMemoryPreferences = _inMemoryPreferences!.copyWith(
        keepScreenAwake: enabled,
      );
      return;
    }
    try {
      await _database.setPreference(
        PreferenceKeys.keepScreenAwakeWorkout,
        enabled ? 'true' : 'false',
      );
    } catch (e, st) {
      logAppError('TrainingPreferencesRepository.setKeepScreenAwake', e, st);
    }
  }

  Future<void> setRestTimerNotificationsEnabled(bool enabled) async {
    if (_inMemoryPreferences != null) {
      _inMemoryPreferences = _inMemoryPreferences!.copyWith(
        restTimerNotificationsEnabled: enabled,
      );
      return;
    }
    try {
      await _database.setPreference(
        PreferenceKeys.restTimerNotificationsEnabled,
        enabled ? 'true' : 'false',
      );
    } catch (e, st) {
      logAppError(
        'TrainingPreferencesRepository.setRestTimerNotificationsEnabled',
        e,
        st,
      );
    }
  }
}
