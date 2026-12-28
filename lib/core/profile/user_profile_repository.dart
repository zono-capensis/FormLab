import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../logging/app_logger.dart';
import 'user_body_profile.dart';

/// Repositorio local offline-first para perfil físico, composición corporal
/// y metadatos de sincronización con MacroLab.
class UserProfileRepository {
  UserProfileRepository({
    AppDatabase? database,
    this._inMemoryProfile,
  }) : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  UserBodyProfile? _inMemoryProfile;

  Future<UserBodyProfile> getProfile() async {
    if (_inMemoryProfile != null) {
      return _inMemoryProfile!;
    }
    try {
      final results = await Future.wait<String?>(<Future<String?>>[
        _database.getPreference(PreferenceKeys.bodyWeightKg),
        _database.getPreference(PreferenceKeys.heightCm),
        _database.getPreference(PreferenceKeys.preferJointSafeExercises),
        _database.getPreference(PreferenceKeys.bodyFatPercent),
        _database.getPreference(PreferenceKeys.trainingGoal),
        _database.getPreference(PreferenceKeys.muscleLevel),
        _database.getPreference(PreferenceKeys.selfAssessedBodyComp),
        _database.getPreference(PreferenceKeys.macrolabProfileSyncedAt),
        _database.getPreference(PreferenceKeys.profileUpdatedAt),
      ]);
      final weight = double.tryParse(results[0] ?? '');
      final height = double.tryParse(results[1] ?? '');
      final preferJointSafe = results[2] == 'true';
      final bodyFat = double.tryParse(results[3] ?? '');
      final goal = TrainingGoal.fromStorage(results[4]);
      final muscleLevel = MuscleLevel.fromStorage(results[5]);
      final selfComp = SelfAssessedBodyComp.fromStorage(results[6]);
      final syncedAt = results[7] != null
          ? DateTime.tryParse(results[7]!)
          : null;
      final updatedAt = results[8] != null
          ? DateTime.tryParse(results[8]!)
          : null;

      return UserBodyProfile(
        bodyWeightKg: (weight != null && weight > 0) ? weight : null,
        heightCm: (height != null && height > 0) ? height : null,
        preferJointSafeExercises: preferJointSafe,
        bodyFatPercent:
            (bodyFat != null && bodyFat > 0 && bodyFat < 70) ? bodyFat : null,
        trainingGoal: goal,
        muscleLevel: muscleLevel,
        selfAssessedBodyComp: selfComp,
        macrolabSyncedAt: syncedAt,
        profileUpdatedAt: updatedAt,
      );
    } catch (e, st) {
      logAppError('UserProfileRepository.getProfile', e, st);
      return const UserBodyProfile();
    }
  }

  Future<void> saveProfile(UserBodyProfile profile) async {
    final normalized = profile.copyWith(
      profileUpdatedAt: profile.profileUpdatedAt ?? DateTime.now(),
    );
    if (_inMemoryProfile != null) {
      _inMemoryProfile = normalized;
      return;
    }
    try {
      await _writeDoubleOrRemove(
        PreferenceKeys.bodyWeightKg,
        normalized.bodyWeightKg,
      );
      await _writeDoubleOrRemove(
        PreferenceKeys.heightCm,
        normalized.heightCm,
      );
      await _database.setPreference(
        PreferenceKeys.preferJointSafeExercises,
        normalized.preferJointSafeExercises ? 'true' : 'false',
      );
      await _writeDoubleOrRemove(
        PreferenceKeys.bodyFatPercent,
        normalized.bodyFatPercent,
      );
      await _writeStringOrRemove(
        PreferenceKeys.trainingGoal,
        normalized.trainingGoal?.storageValue,
      );
      await _writeStringOrRemove(
        PreferenceKeys.muscleLevel,
        normalized.muscleLevel?.storageValue,
      );
      await _writeStringOrRemove(
        PreferenceKeys.selfAssessedBodyComp,
        normalized.selfAssessedBodyComp?.storageValue,
      );
      await _writeStringOrRemove(
        PreferenceKeys.macrolabProfileSyncedAt,
        normalized.macrolabSyncedAt?.toIso8601String(),
      );
      await _writeStringOrRemove(
        PreferenceKeys.profileUpdatedAt,
        normalized.profileUpdatedAt?.toIso8601String(),
      );
    } catch (e, st) {
      logAppError('UserProfileRepository.saveProfile', e, st);
    }
  }

  Future<void> _writeDoubleOrRemove(String key, double? value) async {
    if (value != null && value > 0) {
      await _database.setPreference(key, value.toStringAsFixed(1));
    } else {
      await _database.removePreference(key);
    }
  }

  Future<void> _writeStringOrRemove(String key, String? value) async {
    if (value != null && value.trim().isNotEmpty) {
      await _database.setPreference(key, value.trim());
    } else {
      await _database.removePreference(key);
    }
  }
}
