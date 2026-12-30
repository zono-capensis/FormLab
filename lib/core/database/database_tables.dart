/// Definición centralizada de tablas, columnas y DDL de SQLite para FormLab.
///
/// Evolución controlada de esquema offline-first:
/// - v1: `user_preferences`, `daily_checkins`
/// - v2: `exercises`
/// - v3: `routines`, `routine_exercises`
/// - v4: `workout_sessions`, `workout_sets`, `cardio_sessions`
/// - v5: columnas extendidas de `daily_checkins` + `mobility_routines`, `mobility_steps`, `mobility_logs`
/// - v6: metadatos de impacto/entorno/EN en `exercises` + `set_type` y `superset_group_id` en `workout_sets`
/// - v7: `rir`/`rpe` en `workout_sets`, rangos/incremento en `routine_exercises`, tabla `mesocycles`
/// - v8: tabla `active_workout_drafts` para persistir sesiones activas ante cierres en segundo plano
/// - v9: columna `is_custom` en `exercises` para ejercicios creados por el usuario
/// - v10: `difficulty`, `posture_cues_en`, `common_mistakes` y `common_mistakes_en` en `exercises` (Exercise Library 2.0)
/// - v11: tablas `body_measurements` y `progress_photos` para seguimiento corporal privado offline
abstract final class DatabaseTables {
  static const String databaseName = 'formlab.db';
  static const int databaseVersion = 11;

  // --- Tabla: user_preferences (clave-valor) ---
  static const String userPreferences = 'user_preferences';
  static const String prefKey = 'key';
  static const String prefValue = 'value';
  static const String prefUpdatedAt = 'updated_at';

  static const String createUserPreferencesTable =
      '''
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
  static const String checkinSleepQuality = 'sleep_quality';
  static const String checkinEnergyLevel = 'energy_level';
  static const String checkinStressLevel = 'stress_level';
  static const String checkinSorenessLevel = 'soreness_level';
  static const String checkinSoreMuscles = 'sore_muscles';
  static const String checkinReadinessScore = 'readiness_score';
  static const String checkinReadinessStatus = 'readiness_status';
  static const String checkinNotes = 'notes';
  static const String checkinCreatedAt = 'created_at';
  static const String checkinUpdatedAt = 'updated_at';

  static const String createDailyCheckinsTable =
      '''
    CREATE TABLE $dailyCheckins (
      $checkinId INTEGER PRIMARY KEY AUTOINCREMENT,
      $checkinDate TEXT NOT NULL UNIQUE,
      $checkinSleepHours REAL,
      $checkinSleepQuality INTEGER,
      $checkinEnergyLevel INTEGER,
      $checkinStressLevel INTEGER,
      $checkinSorenessLevel INTEGER,
      $checkinSoreMuscles TEXT,
      $checkinReadinessScore INTEGER,
      $checkinReadinessStatus TEXT NOT NULL DEFAULT 'pending',
      $checkinNotes TEXT,
      $checkinCreatedAt TEXT NOT NULL,
      $checkinUpdatedAt TEXT NOT NULL
    )
  ''';

  static const List<String> migrateDailyCheckinsToV5 = <String>[
    'ALTER TABLE $dailyCheckins ADD COLUMN $checkinSleepQuality INTEGER',
    'ALTER TABLE $dailyCheckins ADD COLUMN $checkinStressLevel INTEGER',
    'ALTER TABLE $dailyCheckins ADD COLUMN $checkinSoreMuscles TEXT',
    'ALTER TABLE $dailyCheckins ADD COLUMN $checkinReadinessScore INTEGER',
  ];

  static const String createDailyCheckinsDateIndex =
      '''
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
  static const String exerciseImpactLevel = 'impact_level';
  static const String exerciseDifficulty = 'difficulty';
  static const String exerciseJointLoadTags = 'joint_load_tags';
  static const String exerciseEnvironment = 'environment';
  static const String exerciseNameEn = 'name_en';
  static const String exerciseDescriptionEn = 'description_en';
  static const String exercisePostureCuesEn = 'posture_cues_en';
  static const String exerciseCommonMistakes = 'common_mistakes';
  static const String exerciseCommonMistakesEn = 'common_mistakes_en';
  static const String exerciseIsCustom = 'is_custom';

  static const String createExercisesTable =
      '''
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
      $exerciseVideoUrl TEXT,
      $exerciseImpactLevel TEXT NOT NULL DEFAULT 'low',
      $exerciseDifficulty TEXT NOT NULL DEFAULT 'intermediate',
      $exerciseJointLoadTags TEXT NOT NULL DEFAULT '[]',
      $exerciseEnvironment TEXT NOT NULL DEFAULT 'gym',
      $exerciseNameEn TEXT,
      $exerciseDescriptionEn TEXT,
      $exercisePostureCuesEn TEXT NOT NULL DEFAULT '[]',
      $exerciseCommonMistakes TEXT NOT NULL DEFAULT '[]',
      $exerciseCommonMistakesEn TEXT NOT NULL DEFAULT '[]',
      $exerciseIsCustom INTEGER NOT NULL DEFAULT 0
    )
  ''';

  static const List<String> migrateExercisesToV10 = <String>[
    "ALTER TABLE $exercises ADD COLUMN $exerciseDifficulty TEXT NOT NULL DEFAULT 'intermediate'",
    "ALTER TABLE $exercises ADD COLUMN $exercisePostureCuesEn TEXT NOT NULL DEFAULT '[]'",
    "ALTER TABLE $exercises ADD COLUMN $exerciseCommonMistakes TEXT NOT NULL DEFAULT '[]'",
    "ALTER TABLE $exercises ADD COLUMN $exerciseCommonMistakesEn TEXT NOT NULL DEFAULT '[]'",
  ];

  static const List<String> migrateExercisesToV9 = <String>[
    'ALTER TABLE $exercises ADD COLUMN $exerciseIsCustom INTEGER NOT NULL DEFAULT 0',
  ];

  static const List<String> migrateExercisesToV6 = <String>[
    "ALTER TABLE $exercises ADD COLUMN $exerciseImpactLevel TEXT NOT NULL DEFAULT 'low'",
    "ALTER TABLE $exercises ADD COLUMN $exerciseJointLoadTags TEXT NOT NULL DEFAULT '[]'",
    "ALTER TABLE $exercises ADD COLUMN $exerciseEnvironment TEXT NOT NULL DEFAULT 'gym'",
    'ALTER TABLE $exercises ADD COLUMN $exerciseNameEn TEXT',
    'ALTER TABLE $exercises ADD COLUMN $exerciseDescriptionEn TEXT',
  ];

  static const String createExercisesEnvironmentIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_exercises_environment
    ON $exercises ($exerciseEnvironment)
  ''';

  static const String createExercisesPrimaryMuscleIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_exercises_primary_muscle
    ON $exercises ($exercisePrimaryMuscle)
  ''';

  static const String createExercisesEquipmentIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_exercises_equipment
    ON $exercises ($exerciseEquipment)
  ''';

  static const String createExercisesPatternIndex =
      '''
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

  static const String createRoutinesTable =
      '''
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
  static const String routineExerciseTargetRepMin = 'target_rep_min';
  static const String routineExerciseTargetRepMax = 'target_rep_max';
  static const String routineExerciseWeightIncrementKg = 'weight_increment_kg';
  static const String routineExerciseRestSeconds = 'rest_seconds';

  static const String createRoutineExercisesTable =
      '''
    CREATE TABLE IF NOT EXISTS $routineExercises (
      $routineExerciseId INTEGER PRIMARY KEY AUTOINCREMENT,
      $routineExerciseRoutineId INTEGER NOT NULL,
      $routineExerciseDayIndex INTEGER NOT NULL,
      $routineExerciseDayName TEXT NOT NULL,
      $routineExerciseExerciseId TEXT NOT NULL,
      $routineExerciseOrderIndex INTEGER NOT NULL,
      $routineExerciseTargetSets INTEGER NOT NULL,
      $routineExerciseTargetReps TEXT NOT NULL,
      $routineExerciseTargetRepMin INTEGER,
      $routineExerciseTargetRepMax INTEGER,
      $routineExerciseWeightIncrementKg REAL,
      $routineExerciseRestSeconds INTEGER NOT NULL,
      FOREIGN KEY ($routineExerciseRoutineId)
        REFERENCES $routines ($routineId)
        ON DELETE CASCADE,
      FOREIGN KEY ($routineExerciseExerciseId)
        REFERENCES $exercises ($exerciseId)
        ON DELETE RESTRICT
    )
  ''';

  static const List<String> migrateRoutineExercisesToV7 = <String>[
    'ALTER TABLE $routineExercises ADD COLUMN $routineExerciseTargetRepMin INTEGER',
    'ALTER TABLE $routineExercises ADD COLUMN $routineExerciseTargetRepMax INTEGER',
    'ALTER TABLE $routineExercises ADD COLUMN $routineExerciseWeightIncrementKg REAL',
  ];

  static const String createRoutineExercisesLookupIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_routine_exercises_routine_day
    ON $routineExercises (
      $routineExerciseRoutineId,
      $routineExerciseDayIndex,
      $routineExerciseOrderIndex
    )
  ''';

  // --- Tabla: workout_sessions (sesiones de fuerza registradas - Fase 4) ---
  static const String workoutSessions = 'workout_sessions';
  static const String workoutSessionId = 'id';
  static const String workoutSessionRoutineId = 'routine_id';
  static const String workoutSessionRoutineDayName = 'routine_day_name';
  static const String workoutSessionStartedAt = 'started_at';
  static const String workoutSessionEndedAt = 'ended_at';
  static const String workoutSessionDurationSeconds = 'duration_seconds';
  static const String workoutSessionTotalVolume = 'total_volume';
  static const String workoutSessionEstimatedCalories = 'estimated_calories';
  static const String workoutSessionNotes = 'notes';

  static const String createWorkoutSessionsTable =
      '''
    CREATE TABLE IF NOT EXISTS $workoutSessions (
      $workoutSessionId INTEGER PRIMARY KEY AUTOINCREMENT,
      $workoutSessionRoutineId INTEGER,
      $workoutSessionRoutineDayName TEXT NOT NULL,
      $workoutSessionStartedAt TEXT NOT NULL,
      $workoutSessionEndedAt TEXT NOT NULL,
      $workoutSessionDurationSeconds INTEGER NOT NULL,
      $workoutSessionTotalVolume REAL NOT NULL,
      $workoutSessionEstimatedCalories INTEGER NOT NULL,
      $workoutSessionNotes TEXT,
      FOREIGN KEY ($workoutSessionRoutineId)
        REFERENCES $routines ($routineId)
        ON DELETE SET NULL
    )
  ''';

  static const String createWorkoutSessionsEndedAtIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_workout_sessions_ended_at
    ON $workoutSessions ($workoutSessionEndedAt DESC)
  ''';

  // --- Tabla: workout_sets (series completadas por ejercicio - Fase 4) ---
  static const String workoutSets = 'workout_sets';
  static const String workoutSetId = 'id';
  static const String workoutSetSessionId = 'session_id';
  static const String workoutSetExerciseId = 'exercise_id';
  static const String workoutSetNumber = 'set_number';
  static const String workoutSetWeightKg = 'weight_kg';
  static const String workoutSetReps = 'reps';
  static const String workoutSetIsCompleted = 'is_completed';
  static const String workoutSetCompletedAt = 'completed_at';
  static const String workoutSetType = 'set_type';
  static const String workoutSetSupersetGroupId = 'superset_group_id';
  static const String workoutSetRir = 'rir';
  static const String workoutSetRpe = 'rpe';

  static const String createWorkoutSetsTable =
      '''
    CREATE TABLE IF NOT EXISTS $workoutSets (
      $workoutSetId INTEGER PRIMARY KEY AUTOINCREMENT,
      $workoutSetSessionId INTEGER NOT NULL,
      $workoutSetExerciseId TEXT NOT NULL,
      $workoutSetNumber INTEGER NOT NULL,
      $workoutSetWeightKg REAL NOT NULL,
      $workoutSetReps INTEGER NOT NULL,
      $workoutSetIsCompleted INTEGER NOT NULL DEFAULT 1,
      $workoutSetCompletedAt TEXT,
      $workoutSetType TEXT NOT NULL DEFAULT 'normal',
      $workoutSetSupersetGroupId TEXT,
      $workoutSetRir INTEGER,
      $workoutSetRpe REAL,
      FOREIGN KEY ($workoutSetSessionId)
        REFERENCES $workoutSessions ($workoutSessionId)
        ON DELETE CASCADE,
      FOREIGN KEY ($workoutSetExerciseId)
        REFERENCES $exercises ($exerciseId)
        ON DELETE RESTRICT
    )
  ''';

  static const List<String> migrateWorkoutSetsToV6 = <String>[
    "ALTER TABLE $workoutSets ADD COLUMN $workoutSetType TEXT NOT NULL DEFAULT 'normal'",
    'ALTER TABLE $workoutSets ADD COLUMN $workoutSetSupersetGroupId TEXT',
  ];

  static const List<String> migrateWorkoutSetsToV7 = <String>[
    'ALTER TABLE $workoutSets ADD COLUMN $workoutSetRir INTEGER',
    'ALTER TABLE $workoutSets ADD COLUMN $workoutSetRpe REAL',
  ];

  static const String createWorkoutSetsSessionIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_workout_sets_session
    ON $workoutSets (
      $workoutSetSessionId,
      $workoutSetExerciseId,
      $workoutSetNumber
    )
  ''';

  static const String createWorkoutSetsExerciseHistoryIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_workout_sets_exercise_history
    ON $workoutSets (
      $workoutSetExerciseId,
      $workoutSetIsCompleted,
      $workoutSetSessionId DESC
    )
  ''';

  // --- Tabla: cardio_sessions (sesiones de cardio y caminadora - Fase 4) ---
  static const String cardioSessions = 'cardio_sessions';
  static const String cardioId = 'id';
  static const String cardioType = 'type';
  static const String cardioDurationMinutes = 'duration_minutes';
  static const String cardioInclinePercent = 'incline_percent';
  static const String cardioSpeedKmh = 'speed_kmh';
  static const String cardioDistanceKm = 'distance_km';
  static const String cardioSteps = 'steps';
  static const String cardioEstimatedCalories = 'estimated_calories';
  static const String cardioNotes = 'notes';
  static const String cardioCreatedAt = 'created_at';

  static const String createCardioSessionsTable =
      '''
    CREATE TABLE IF NOT EXISTS $cardioSessions (
      $cardioId INTEGER PRIMARY KEY AUTOINCREMENT,
      $cardioType TEXT NOT NULL,
      $cardioDurationMinutes INTEGER NOT NULL,
      $cardioInclinePercent REAL,
      $cardioSpeedKmh REAL,
      $cardioDistanceKm REAL,
      $cardioSteps INTEGER,
      $cardioEstimatedCalories INTEGER NOT NULL,
      $cardioNotes TEXT,
      $cardioCreatedAt TEXT NOT NULL
    )
  ''';

  static const String createCardioSessionsCreatedAtIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_cardio_sessions_created_at
    ON $cardioSessions ($cardioCreatedAt DESC)
  ''';

  // --- Tablas de Movilidad Postural (Fase 6) ---
  static const String mobilityRoutines = 'mobility_routines';
  static const String mobilityRoutineId = 'id';
  static const String mobilityRoutineName = 'name';
  static const String mobilityRoutineCategory = 'category';
  static const String mobilityRoutineEstimatedMinutes = 'estimated_minutes';
  static const String mobilityRoutineDescription = 'description';

  static const String createMobilityRoutinesTable =
      '''
    CREATE TABLE IF NOT EXISTS $mobilityRoutines (
      $mobilityRoutineId TEXT PRIMARY KEY,
      $mobilityRoutineName TEXT NOT NULL,
      $mobilityRoutineCategory TEXT NOT NULL,
      $mobilityRoutineEstimatedMinutes INTEGER NOT NULL,
      $mobilityRoutineDescription TEXT NOT NULL
    )
  ''';

  static const String mobilitySteps = 'mobility_steps';
  static const String mobilityStepId = 'id';
  static const String mobilityStepRoutineId = 'routine_id';
  static const String mobilityStepOrderIndex = 'order_index';
  static const String mobilityStepTitle = 'title';
  static const String mobilityStepInstruction = 'instruction';
  static const String mobilityStepDurationSeconds = 'duration_seconds';
  static const String mobilityStepSideAware = 'side_aware';

  static const String createMobilityStepsTable =
      '''
    CREATE TABLE IF NOT EXISTS $mobilitySteps (
      $mobilityStepId INTEGER PRIMARY KEY AUTOINCREMENT,
      $mobilityStepRoutineId TEXT NOT NULL,
      $mobilityStepOrderIndex INTEGER NOT NULL,
      $mobilityStepTitle TEXT NOT NULL,
      $mobilityStepInstruction TEXT NOT NULL,
      $mobilityStepDurationSeconds INTEGER NOT NULL,
      $mobilityStepSideAware INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY ($mobilityStepRoutineId)
        REFERENCES $mobilityRoutines ($mobilityRoutineId)
        ON DELETE CASCADE
    )
  ''';

  static const String createMobilityStepsIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_mobility_steps_routine
    ON $mobilitySteps ($mobilityStepRoutineId, $mobilityStepOrderIndex)
  ''';

  static const String mobilityLogs = 'mobility_logs';
  static const String mobilityLogId = 'id';
  static const String mobilityLogRoutineId = 'routine_id';
  static const String mobilityLogDurationSeconds = 'duration_seconds';
  static const String mobilityLogCompletedAt = 'completed_at';

  static const String createMobilityLogsTable =
      '''
    CREATE TABLE IF NOT EXISTS $mobilityLogs (
      $mobilityLogId INTEGER PRIMARY KEY AUTOINCREMENT,
      $mobilityLogRoutineId TEXT NOT NULL,
      $mobilityLogDurationSeconds INTEGER NOT NULL,
      $mobilityLogCompletedAt TEXT NOT NULL,
      FOREIGN KEY ($mobilityLogRoutineId)
        REFERENCES $mobilityRoutines ($mobilityRoutineId)
        ON DELETE CASCADE
    )
  ''';

  static const String createMobilityLogsCompletedAtIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_mobility_logs_completed_at
    ON $mobilityLogs ($mobilityLogCompletedAt DESC)
  ''';

  // --- Tabla: mesocycles (periodización y semanas de descarga - v1.4) ---
  static const String mesocycles = 'mesocycles';
  static const String mesocycleId = 'id';
  static const String mesocycleName = 'name';
  static const String mesocycleTotalWeeks = 'total_weeks';
  static const String mesocycleCurrentWeek = 'current_week';
  static const String mesocycleIncludeDeloadWeek = 'include_deload_week';
  static const String mesocycleStartDate = 'start_date';
  static const String mesocycleIsActive = 'is_active';
  static const String mesocycleNotes = 'notes';

  static const String createMesocyclesTable =
      '''
    CREATE TABLE IF NOT EXISTS $mesocycles (
      $mesocycleId INTEGER PRIMARY KEY AUTOINCREMENT,
      $mesocycleName TEXT NOT NULL,
      $mesocycleTotalWeeks INTEGER NOT NULL DEFAULT 5,
      $mesocycleCurrentWeek INTEGER NOT NULL DEFAULT 1,
      $mesocycleIncludeDeloadWeek INTEGER NOT NULL DEFAULT 1,
      $mesocycleStartDate TEXT NOT NULL,
      $mesocycleIsActive INTEGER NOT NULL DEFAULT 1,
      $mesocycleNotes TEXT
    )
  ''';

  // --- Tabla: active_workout_drafts (borrador persistente de sesión activa - v8) ---
  static const String activeWorkoutDrafts = 'active_workout_drafts';
  static const String draftId = 'id';
  static const String draftRoutineId = 'routine_id';
  static const String draftRoutineDayName = 'routine_day_name';
  static const String draftStartedAt = 'started_at';
  static const String draftUpdatedAt = 'updated_at';
  static const String draftNotes = 'notes';
  static const String draftPayloadJson = 'payload_json';

  static const String createActiveWorkoutDraftsTable =
      '''
    CREATE TABLE IF NOT EXISTS $activeWorkoutDrafts (
      $draftId INTEGER PRIMARY KEY CHECK ($draftId = 1),
      $draftRoutineId INTEGER,
      $draftRoutineDayName TEXT NOT NULL,
      $draftStartedAt TEXT NOT NULL,
      $draftUpdatedAt TEXT NOT NULL,
      $draftNotes TEXT,
      $draftPayloadJson TEXT NOT NULL
    )
  ''';

  // --- Tabla: body_measurements (medidas corporales privadas - v11) ---
  static const String bodyMeasurements = 'body_measurements';
  static const String bodyMeasurementId = 'id';
  static const String bodyMeasurementRecordedAt = 'recorded_at';
  static const String bodyMeasurementWeightKg = 'weight_kg';
  static const String bodyMeasurementBodyFatPercent = 'body_fat_percent';
  static const String bodyMeasurementWaistCm = 'waist_cm';
  static const String bodyMeasurementChestCm = 'chest_cm';
  static const String bodyMeasurementArmLeftCm = 'arm_left_cm';
  static const String bodyMeasurementArmRightCm = 'arm_right_cm';
  static const String bodyMeasurementThighLeftCm = 'thigh_left_cm';
  static const String bodyMeasurementThighRightCm = 'thigh_right_cm';
  static const String bodyMeasurementHipCm = 'hip_cm';
  static const String bodyMeasurementNeckCm = 'neck_cm';
  static const String bodyMeasurementNotes = 'notes';

  static const String createBodyMeasurementsTable =
      '''
    CREATE TABLE IF NOT EXISTS $bodyMeasurements (
      $bodyMeasurementId INTEGER PRIMARY KEY AUTOINCREMENT,
      $bodyMeasurementRecordedAt TEXT NOT NULL,
      $bodyMeasurementWeightKg REAL,
      $bodyMeasurementBodyFatPercent REAL,
      $bodyMeasurementWaistCm REAL,
      $bodyMeasurementChestCm REAL,
      $bodyMeasurementArmLeftCm REAL,
      $bodyMeasurementArmRightCm REAL,
      $bodyMeasurementThighLeftCm REAL,
      $bodyMeasurementThighRightCm REAL,
      $bodyMeasurementHipCm REAL,
      $bodyMeasurementNeckCm REAL,
      $bodyMeasurementNotes TEXT
    )
  ''';

  static const String createBodyMeasurementsRecordedAtIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_body_measurements_recorded_at
    ON $bodyMeasurements ($bodyMeasurementRecordedAt DESC)
  ''';

  // --- Tabla: progress_photos (fotos privadas internas - v11) ---
  static const String progressPhotos = 'progress_photos';
  static const String progressPhotoId = 'id';
  static const String progressPhotoRecordedAt = 'recorded_at';
  static const String progressPhotoAngle = 'angle';
  static const String progressPhotoLocalPath = 'local_path';
  static const String progressPhotoNotes = 'notes';

  static const String createProgressPhotosTable =
      '''
    CREATE TABLE IF NOT EXISTS $progressPhotos (
      $progressPhotoId INTEGER PRIMARY KEY AUTOINCREMENT,
      $progressPhotoRecordedAt TEXT NOT NULL,
      $progressPhotoAngle TEXT NOT NULL,
      $progressPhotoLocalPath TEXT NOT NULL,
      $progressPhotoNotes TEXT
    )
  ''';

  static const String createProgressPhotosAngleDateIndex =
      '''
    CREATE INDEX IF NOT EXISTS idx_progress_photos_angle_date
    ON $progressPhotos ($progressPhotoAngle, $progressPhotoRecordedAt DESC)
  ''';
}

/// Claves estándar almacenadas en la tabla `user_preferences`.
abstract final class PreferenceKeys {
  static const String themeMode = 'theme_mode';
  static const String weightUnit = 'weight_unit';
  static const String macrolabConnected = 'macrolab_connected';
  static const String cheflabConnected = 'cheflab_connected';
  static const String mobilityReminderEnabled = 'mobility_reminder_enabled';
  static const String mobilityReminderTime = 'mobility_reminder_time';
  static const String healthConnectEnabled = 'health_connect_enabled';
  static const String bodyWeightKg = 'body_weight_kg';
  static const String heightCm = 'height_cm';
  static const String preferJointSafeExercises = 'prefer_joint_safe_exercises';
  static const String bodyFatPercent = 'body_fat_percent';
  static const String trainingGoal = 'training_goal';
  static const String muscleLevel = 'muscle_level';
  static const String selfAssessedBodyComp = 'self_assessed_body_comp';
  static const String macrolabProfileSyncedAt = 'macrolab_profile_synced_at';
  static const String profileUpdatedAt = 'profile_updated_at';
  static const String keepScreenAwakeWorkout = 'keep_screen_awake_workout';
  static const String restTimerNotificationsEnabled =
      'rest_timer_notifications_enabled';
}
