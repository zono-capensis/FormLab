/// Definición centralizada de tablas, columnas y DDL de SQLite para FormLab.
///
/// Evolución controlada de esquema offline-first:
/// - v1: `user_preferences`, `daily_checkins`
/// - v2: `exercises`
/// - v3: `routines`, `routine_exercises`
abstract final class DatabaseTables {
  static const String databaseName = 'formlab.db';
  static const int databaseVersion = 3;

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

  // --- Tabla: routines (rutinas manuales y generadas offline - Fase 3) ---
  static const String routines = 'routines';
  static const String routineId = 'id';
  static const String routineName = 'name';
  static const String routineDescription = 'description';
  static const String routineGoal = 'goal';
  static const String routineDaysPerWeek = 'days_per_week';
  static const String routineEstimatedMinutes = 'estimated_minutes';
  static const String routineIsGenerated = 'is_generated';
  static const String routineCreatedAt = 'created_at';

  static const String createRoutinesTable = '''
    CREATE TABLE IF NOT EXISTS $routines (
      $routineId INTEGER PRIMARY KEY AUTOINCREMENT,
      $routineName TEXT NOT NULL,
      $routineDescription TEXT NOT NULL,
      $routineGoal TEXT NOT NULL,
      $routineDaysPerWeek INTEGER NOT NULL,
      $routineEstimatedMinutes INTEGER NOT NULL,
      $routineIsGenerated INTEGER NOT NULL DEFAULT 0,
      $routineCreatedAt TEXT NOT NULL
    )
  ''';

  // --- Tabla: routine_exercises (ejercicios y prescripción por día - Fase 3) ---
  static const String routineExercises = 'routine_exercises';
  static const String routineExerciseId = 'id';
  static const String routineExerciseRoutineId = 'routine_id';
  static const String routineExerciseDayIndex = 'day_index';
  static const String routineExerciseDayName = 'day_name';
  static const String routineExerciseExerciseId = 'exercise_id';
  static const String routineExerciseOrderIndex = 'order_index';
  static const String routineExerciseTargetSets = 'target_sets';
  static const String routineExerciseTargetReps = 'target_reps';
  static const String routineExerciseRestSeconds = 'rest_seconds';

  static const String createRoutineExercisesTable = '''
    CREATE TABLE IF NOT EXISTS $routineExercises (
      $routineExerciseId INTEGER PRIMARY KEY AUTOINCREMENT,
      $routineExerciseRoutineId INTEGER NOT NULL,
      $routineExerciseDayIndex INTEGER NOT NULL,
      $routineExerciseDayName TEXT NOT NULL,
      $routineExerciseExerciseId TEXT NOT NULL,
      $routineExerciseOrderIndex INTEGER NOT NULL,
      $routineExerciseTargetSets INTEGER NOT NULL,
      $routineExerciseTargetReps TEXT NOT NULL,
      $routineExerciseRestSeconds INTEGER NOT NULL,
      FOREIGN KEY ($routineExerciseRoutineId)
        REFERENCES $routines ($routineId)
        ON DELETE CASCADE,
      FOREIGN KEY ($routineExerciseExerciseId)
        REFERENCES $exercises ($exerciseId)
        ON DELETE RESTRICT
    )
  ''';

  static const String createRoutineExercisesLookupIndex = '''
    CREATE INDEX IF NOT EXISTS idx_routine_exercises_routine_day
    ON $routineExercises (
      $routineExerciseRoutineId,
      $routineExerciseDayIndex,
      $routineExerciseOrderIndex
    )
  ''';
}

/// Claves estándar almacenadas en la tabla `user_preferences`.
abstract final class PreferenceKeys {
  static const String themeMode = 'theme_mode';
  static const String weightUnit = 'weight_unit';
  static const String macrolabConnected = 'macrolab_connected';
  static const String chefiaConnected = 'chefia_connected';
}
