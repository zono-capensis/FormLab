import '../database/app_database.dart';
import '../database/database_tables.dart';
import 'user_body_profile.dart';

/// Repositorio local offline-first para el perfil físico y modo bajo impacto.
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
      ]);
      final weight = double.tryParse(results[0] ?? '');
      final height = double.tryParse(results[1] ?? '');
      final preferJointSafe = results[2] == 'true';
      return UserBodyProfile(
        bodyWeightKg: (weight != null && weight > 0) ? weight : null,
        heightCm: (height != null && height > 0) ? height : null,
        preferJointSafeExercises: preferJointSafe,
      );
    } catch (_) {
      return const UserBodyProfile();
    }
  }

  Future<void> saveProfile(UserBodyProfile profile) async {
    if (_inMemoryProfile != null) {
      _inMemoryProfile = profile;
      return;
    }
    try {
      if (profile.bodyWeightKg != null && profile.bodyWeightKg! > 0) {
        await _database.setPreference(
          PreferenceKeys.bodyWeightKg,
          profile.bodyWeightKg!.toStringAsFixed(1),
        );
      } else {
        await _database.removePreference(PreferenceKeys.bodyWeightKg);
      }

      if (profile.heightCm != null && profile.heightCm! > 0) {
        await _database.setPreference(
          PreferenceKeys.heightCm,
          profile.heightCm!.toStringAsFixed(1),
        );
      } else {
        await _database.removePreference(PreferenceKeys.heightCm);
      }

      await _database.setPreference(
        PreferenceKeys.preferJointSafeExercises,
        profile.preferJointSafeExercises ? 'true' : 'false',
      );
    } catch (_) {
      // Respaldo seguro en entornos sin SQLite nativo.
    }
  }
}
