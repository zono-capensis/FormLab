import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_tables.dart';
import 'models/daily_checkin.dart';

/// Capa de almacenamiento local offline-first basada en SQLite (`sqflite`).
///
/// Gestiona el ciclo de vida de la base de datos y expone operaciones CRUD
/// tipadas para el esquema inicial (`user_preferences` y `daily_checkins`).
class AppDatabase {
  AppDatabase._internal({
    this._databaseFactory,
    this._databasePathOverride,
  });

  /// Instancia compartida para la ejecución normal de la aplicación.
  static final AppDatabase instance = AppDatabase._internal();

  /// Constructor auxiliar para pruebas unitarias (ej. BD en memoria con FFI).
  factory AppDatabase.forTesting({
    required DatabaseFactory databaseFactory,
    String path = inMemoryDatabasePath,
  }) {
    return AppDatabase._internal(
      databaseFactory: databaseFactory,
      databasePathOverride: path,
    );
  }

  final DatabaseFactory? _databaseFactory;
  final String? _databasePathOverride;
  Database? _database;

  /// Indica si la conexión SQLite ya está inicializada y abierta.
  bool get isOpen => _database?.isOpen ?? false;

  /// Devuelve la instancia abierta de SQLite, inicializándola bajo demanda.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final dbPath = _databasePathOverride ??
        p.join(await factory.getDatabasesPath(), DatabaseTables.databaseName);

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: DatabaseTables.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseTables.createUserPreferencesTable);
    await db.execute(DatabaseTables.createDailyCheckinsTable);
    await db.execute(DatabaseTables.createDailyCheckinsDateIndex);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Las migraciones incrementales para Fases 2 y 3 (ejercicios, rutinas,
    // sesiones activas) se añadirán aquí manteniendo compatibilidad offline.
  }

  // ---------------------------------------------------------------------------
  // Preferencias de usuario (`user_preferences`)
  // ---------------------------------------------------------------------------

  Future<String?> getPreference(String key) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.userPreferences,
      columns: const <String>[DatabaseTables.prefValue],
      where: '${DatabaseTables.prefKey} = ?',
      whereArgs: <Object>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first[DatabaseTables.prefValue] as String?;
  }

  Future<void> setPreference(String key, String value) async {
    final db = await database;
    await db.insert(
      DatabaseTables.userPreferences,
      <String, Object?>{
        DatabaseTables.prefKey: key,
        DatabaseTables.prefValue: value,
        DatabaseTables.prefUpdatedAt: DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removePreference(String key) async {
    final db = await database;
    await db.delete(
      DatabaseTables.userPreferences,
      where: '${DatabaseTables.prefKey} = ?',
      whereArgs: <Object>[key],
    );
  }

  // ---------------------------------------------------------------------------
  // Check-ins diarios (`daily_checkins`)
  // ---------------------------------------------------------------------------

  Future<DailyCheckin?> getCheckinByDate(String isoDate) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.dailyCheckins,
      where: '${DatabaseTables.checkinDate} = ?',
      whereArgs: <Object>[isoDate],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return DailyCheckin.fromMap(rows.first);
  }

  Future<List<DailyCheckin>> getRecentCheckins({int limit = 14}) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.dailyCheckins,
      orderBy: '${DatabaseTables.checkinDate} DESC',
      limit: limit,
    );
    return rows.map(DailyCheckin.fromMap).toList(growable: false);
  }

  Future<int> upsertDailyCheckin(DailyCheckin checkin) async {
    final db = await database;
    return db.insert(
      DatabaseTables.dailyCheckins,
      checkin.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Cierra la conexión de base de datos de forma segura.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
