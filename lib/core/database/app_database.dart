import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/workout/data/exercise_seed.dart';
import '../../features/workout/domain/exercise.dart';
import 'database_tables.dart';
import 'models/daily_checkin.dart';

/// Capa de almacenamiento local offline-first basada en SQLite (`sqflite`).
///
/// Gestiona el ciclo de vida de la base de datos, migraciones, carga semilla
/// automática del catálogo de ejercicios y operaciones CRUD tipadas.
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
        onOpen: _onOpen,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseTables.createUserPreferencesTable);
    await db.execute(DatabaseTables.createDailyCheckinsTable);
    await db.execute(DatabaseTables.createDailyCheckinsDateIndex);
    await _createExercisesSchema(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createExercisesSchema(db);
    }
  }

  Future<void> _onOpen(Database db) async {
    await _seedExercisesIfEmpty(db);
  }

  Future<void> _createExercisesSchema(Database db) async {
    await db.execute(DatabaseTables.createExercisesTable);
    await db.execute(DatabaseTables.createExercisesPrimaryMuscleIndex);
    await db.execute(DatabaseTables.createExercisesEquipmentIndex);
    await db.execute(DatabaseTables.createExercisesPatternIndex);
  }

  Future<void> _seedExercisesIfEmpty(Database db) async {
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseTables.exercises}',
          ),
        ) ??
        0;
    if (count > 0) {
      return;
    }

    final batch = db.batch();
    for (final exercise in initialExerciseSeed) {
      batch.insert(
        DatabaseTables.exercises,
        exercise.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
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

  // ---------------------------------------------------------------------------
  // Catálogo de ejercicios (`exercises`)
  // ---------------------------------------------------------------------------

  Future<List<Exercise>> getExercises({
    MuscleGroup? primaryMuscle,
    EquipmentType? equipment,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object>[];

    if (primaryMuscle != null) {
      whereClauses.add('${DatabaseTables.exercisePrimaryMuscle} = ?');
      whereArgs.add(primaryMuscle.dbValue);
    }
    if (equipment != null) {
      whereClauses.add('${DatabaseTables.exerciseEquipment} = ?');
      whereArgs.add(equipment.dbValue);
    }

    final rows = await db.query(
      DatabaseTables.exercises,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: '${DatabaseTables.exerciseName} ASC',
    );
    return rows.map(Exercise.fromMap).toList(growable: false);
  }

  Future<Exercise?> getExerciseById(String id) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.exercises,
      where: '${DatabaseTables.exerciseId} = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Exercise.fromMap(rows.first);
  }

  Future<int> countExercises() async {
    final db = await database;
    return Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseTables.exercises}',
          ),
        ) ??
        0;
  }

  Future<void> upsertExercise(Exercise exercise) async {
    final db = await database;
    await db.insert(
      DatabaseTables.exercises,
      exercise.toMap(),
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
