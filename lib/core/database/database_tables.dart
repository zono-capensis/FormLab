/// Definición centralizada de tablas, columnas y DDL de SQLite para FormLab.
///
/// Diseñada para crecer en Fases 2 y 3 (ejercicios, rutinas, sesiones activas)
/// manteniendo versiones controladas de migración.
abstract final class DatabaseTables {
  static const String databaseName = 'formlab.db';
  static const int databaseVersion = 1;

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
}

/// Claves estándar almacenadas en la tabla `user_preferences`.
abstract final class PreferenceKeys {
  static const String themeMode = 'theme_mode';
  static const String weightUnit = 'weight_unit';
  static const String macrolabConnected = 'macrolab_connected';
  static const String chefiaConnected = 'chefia_connected';
}
