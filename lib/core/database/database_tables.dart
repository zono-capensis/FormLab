/// Definición centralizada de tablas, columnas y DDL de SQLite para FormLab.
///
/// Diseñada para crecer en Fases 2 y 3 (ejercicios, rutinas, sesiones activas)
/// manteniendo versiones controladas de migración.
abstract final class DatabaseTables {
  static const String databaseName = 'formlab.db';
  static const int databaseVersion = 2;

  // --- Tabla: user_preferences (clave-valor) ---
  static const String userPreferences = 'user_preferences';
  static const String prefKey = 'key';
  static const String prefValue = 'value';
  static const String prefUpdatedAt = 'updated_at';

  static const String createUserPreferencesTable = '''
    CREATE TABLE $userPreferences (
      $prefKey TEXT PRIMARY KEY,
      $prefValue TEXT NOT NULL,
      $prefUpdatedAt TEXT NOT NULL
    )
  ''';

  // --- Tabla: daily_checkins (check-in diario de sueño/energía/readiness) ---
  static const String dailyCheckins = 'daily_checkins';
  static const String checkinId = 'id';
  static const String checkinDate = 'checkin_date';
  static const String checkinSleepHours = 'sleep_hours';
  static const String checkinEnergyLevel = 'energy_level';
  static const String checkinSorenessLevel = 'soreness_level';
  static const String checkinReadinessStatus = 'readiness_status';
  static const String checkinNotes = 'notes';
  static const String checkinCreatedAt = 'created_at';
  static const String checkinUpdatedAt = 'updated_at';

  static const String createDailyCheckinsTable = '''
    CREATE TABLE $dailyCheckins (
      $checkinId INTEGER PRIMARY KEY AUTOINCREMENT,
      $checkinDate TEXT NOT NULL UNIQUE,
      $checkinSleepHours REAL,
      $checkinEnergyLevel INTEGER,
      $checkinSorenessLevel INTEGER,
      $checkinReadinessStatus TEXT NOT NULL DEFAULT 'pending',
      $checkinNotes TEXT,
      $checkinCreatedAt TEXT NOT NULL,
      $checkinUpdatedAt TEXT NOT NULL
    )
  ''';

  static const String createDailyCheckinsDateIndex = '''
    CREATE INDEX idx_daily_checkins_date
    ON $dailyCheckins ($checkinDate DESC)
  ''';

  // --- Tabla: exercises (catálogo de ejercicios y guía postural - Fase 2) ---
  static const String exercises = 'exercises';
  static const String exerciseId = 'id';
  static const String exerciseName = 'name';
  static const String exerciseDescription = 'description';
  static const String exercisePrimaryMuscle = 'primary_muscle';
  static const String exerciseSecondaryMuscles = 'secondary_muscles';
  static const String exerciseMovementPattern = 'movement_pattern';
  static const String exerciseEquipment = 'equipment';
  static const String exerciseFatigueLevel = 'fatigue_level';
  static const String exerciseJointFriendlyTags = 'joint_friendly_tags';
  static const String exercisePostureCues = 'posture_cues';
  static const String exerciseCommonMistake = 'common_mistake';
  static const String exerciseMediaAsset = 'media_asset';
  static const String exerciseVideoUrl = 'video_url';

  static const String createExercisesTable = '''
    CREATE TABLE IF NOT EXISTS $exercises (
      $exerciseId TEXT PRIMARY KEY,
      $exerciseName TEXT NOT NULL,
      $exerciseDescription TEXT NOT NULL,
      $exercisePrimaryMuscle TEXT NOT NULL,
      $exerciseSecondaryMuscles TEXT NOT NULL,
      $exerciseMovementPattern TEXT NOT NULL,
      $exerciseEquipment TEXT NOT NULL,
      $exerciseFatigueLevel TEXT NOT NULL,
      $exerciseJointFriendlyTags TEXT NOT NULL,
      $exercisePostureCues TEXT NOT NULL,
      $exerciseCommonMistake TEXT NOT NULL,
      $exerciseMediaAsset TEXT,
      $exerciseVideoUrl TEXT
    )
  ''';

  static const String createExercisesPrimaryMuscleIndex = '''
    CREATE INDEX IF NOT EXISTS idx_exercises_primary_muscle
    ON $exercises ($exercisePrimaryMuscle)
  ''';

  static const String createExercisesEquipmentIndex = '''
    CREATE INDEX IF NOT EXISTS idx_exercises_equipment
    ON $exercises ($exerciseEquipment)
  ''';

  static const String createExercisesPatternIndex = '''
    CREATE INDEX IF NOT EXISTS idx_exercises_movement_pattern
    ON $exercises ($exerciseMovementPattern)
  ''';
}

/// Claves estándar almacenadas en la tabla `user_preferences`.
abstract final class PreferenceKeys {
  static const String themeMode = 'theme_mode';
  static const String weightUnit = 'weight_unit';
  static const String macrolabConnected = 'macrolab_connected';
  static const String chefiaConnected = 'chefia_connected';
}
