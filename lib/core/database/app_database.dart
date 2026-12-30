import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/mobility/data/mobility_seed.dart';
import '../../features/mobility/domain/mobility_routine.dart';
import '../../features/progress/domain/body_measurement.dart';
import '../../features/workout/data/exercise_seed.dart';
import '../../features/workout/domain/active_workout_draft.dart';
import '../../features/workout/domain/cardio_session.dart';
import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/mesocycle.dart';
import '../../features/workout/domain/routine.dart';
import '../../features/workout/domain/workout_session.dart';
import '../logging/app_logger.dart';
import 'database_tables.dart';
import 'models/daily_checkin.dart';

/// Capa de almacenamiento local offline-first basada en SQLite (`sqflite`).
///
/// Gestiona el ciclo de vida de la base de datos, migraciones, carga semilla
/// automática del catálogo de ejercicios y operaciones CRUD tipadas.
class AppDatabase {
  AppDatabase._internal({this._databaseFactory, this._databasePathOverride});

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

  /// Ejecuta [action] dentro de una única transacción atómica de SQLite.
  Future<T> runInTransaction<T>(
    Future<T> Function(Transaction txn) action,
  ) async {
    final db = await database;
    return db.transaction(action);
  }

  Future<Database> _openDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final dbPath =
        _databasePathOverride ??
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
    await _createRoutinesSchema(db);
    await _createSessionAndCardioSchema(db);
    await _createMobilitySchema(db);
    await db.execute(DatabaseTables.createMesocyclesTable);
    await db.execute(DatabaseTables.createActiveWorkoutDraftsTable);
    await _createBodyTrackingSchema(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createExercisesSchema(db);
    }
    if (oldVersion < 3) {
      await _createRoutinesSchema(db);
    }
    if (oldVersion < 4) {
      await _createSessionAndCardioSchema(db);
    }
    if (oldVersion < 5) {
      for (final statement in DatabaseTables.migrateDailyCheckinsToV5) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateV5',
        );
      }
      await _createMobilitySchema(db);
    }
    if (oldVersion < 6) {
      for (final statement in DatabaseTables.migrateExercisesToV6) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateExercisesV6',
        );
      }
      await db.execute(DatabaseTables.createExercisesEnvironmentIndex);
      for (final statement in DatabaseTables.migrateWorkoutSetsToV6) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateWorkoutSetsV6',
        );
      }
    }
    if (oldVersion < 7) {
      for (final statement in DatabaseTables.migrateRoutineExercisesToV7) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateRoutineExercisesV7',
        );
      }
      for (final statement in DatabaseTables.migrateWorkoutSetsToV7) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateWorkoutSetsV7',
        );
      }
      await db.execute(DatabaseTables.createMesocyclesTable);
    }
    if (oldVersion < 8) {
      await db.execute(DatabaseTables.createActiveWorkoutDraftsTable);
    }
    if (oldVersion < 9) {
      for (final statement in DatabaseTables.migrateExercisesToV9) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateExercisesV9',
        );
      }
    }
    if (oldVersion < 10) {
      for (final statement in DatabaseTables.migrateExercisesToV10) {
        await _executeAddColumnMigration(
          db,
          statement,
          context: 'AppDatabase.migrateExercisesV10',
        );
      }
    }
    if (oldVersion < 10) {
      // Ejecutar tras completar todas las migraciones de columnas en `exercises`
      // para insertar nuevos ejercicios base y sincronizar metadatos bilingües.
      await _syncSeedExercisesMetadata(db);
    }
    if (oldVersion < 11) {
      await _createBodyTrackingSchema(db);
    }
  }

  Future<void> _executeAddColumnMigration(
    Database db,
    String statement, {
    required String context,
  }) async {
    try {
      await db.execute(statement);
    } catch (e, st) {
      if (_isDuplicateColumnError(e)) {
        logAppError('$context (duplicate column skipped)', e, st);
        return;
      }
      logAppError(context, e, st);
      rethrow;
    }
  }

  static bool _isDuplicateColumnError(Object error) {
    if (error is! DatabaseException) {
      return false;
    }
    return error.toString().toLowerCase().contains('duplicate column name');
  }

  Future<void> _onOpen(Database db) async {
    await _seedExercisesIfEmpty(db);
    await _seedMobilityIfEmpty(db);
  }

  Future<void> _createExercisesSchema(Database db) async {
    await db.execute(DatabaseTables.createExercisesTable);
    await db.execute(DatabaseTables.createExercisesPrimaryMuscleIndex);
    await db.execute(DatabaseTables.createExercisesEquipmentIndex);
    await db.execute(DatabaseTables.createExercisesPatternIndex);
    await db.execute(DatabaseTables.createExercisesEnvironmentIndex);
  }

  Future<void> _createRoutinesSchema(Database db) async {
    await db.execute(DatabaseTables.createRoutinesTable);
    await db.execute(DatabaseTables.createRoutineExercisesTable);
    await db.execute(DatabaseTables.createRoutineExercisesLookupIndex);
  }

  Future<void> _createSessionAndCardioSchema(Database db) async {
    await db.execute(DatabaseTables.createWorkoutSessionsTable);
    await db.execute(DatabaseTables.createWorkoutSessionsEndedAtIndex);
    await db.execute(DatabaseTables.createWorkoutSetsTable);
    await db.execute(DatabaseTables.createWorkoutSetsSessionIndex);
    await db.execute(DatabaseTables.createWorkoutSetsExerciseHistoryIndex);
    await db.execute(DatabaseTables.createCardioSessionsTable);
    await db.execute(DatabaseTables.createCardioSessionsCreatedAtIndex);
  }

  Future<void> _createMobilitySchema(Database db) async {
    await db.execute(DatabaseTables.createMobilityRoutinesTable);
    await db.execute(DatabaseTables.createMobilityStepsTable);
    await db.execute(DatabaseTables.createMobilityStepsIndex);
    await db.execute(DatabaseTables.createMobilityLogsTable);
    await db.execute(DatabaseTables.createMobilityLogsCompletedAtIndex);
  }

  Future<void> _createBodyTrackingSchema(Database db) async {
    await db.execute(DatabaseTables.createBodyMeasurementsTable);
    await db.execute(DatabaseTables.createBodyMeasurementsRecordedAtIndex);
    await db.execute(DatabaseTables.createProgressPhotosTable);
    await db.execute(DatabaseTables.createProgressPhotosAngleDateIndex);
  }

  Future<void> _seedMobilityIfEmpty(Database db) async {
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseTables.mobilityRoutines}',
          ),
        ) ??
        0;
    if (count > 0) {
      return;
    }

    final batch = db.batch();
    for (final routine in initialMobilitySeed) {
      batch.insert(
        DatabaseTables.mobilityRoutines,
        routine.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      for (final step in routine.steps) {
        final stepMap = step.toMap()..remove(DatabaseTables.mobilityStepId);
        batch.insert(DatabaseTables.mobilitySteps, stepMap);
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> _seedExercisesIfEmpty(Database db) async {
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

  Future<void> _syncSeedExercisesMetadata(Database db) async {
    final batch = db.batch();
    for (final exercise in initialExerciseSeed) {
      final map = exercise.toMap();
      batch.insert(
        DatabaseTables.exercises,
        map,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      batch.update(
        DatabaseTables.exercises,
        <String, Object?>{
          DatabaseTables.exerciseImpactLevel:
              map[DatabaseTables.exerciseImpactLevel],
          DatabaseTables.exerciseDifficulty:
              map[DatabaseTables.exerciseDifficulty],
          DatabaseTables.exerciseJointLoadTags:
              map[DatabaseTables.exerciseJointLoadTags],
          DatabaseTables.exerciseEnvironment:
              map[DatabaseTables.exerciseEnvironment],
          DatabaseTables.exerciseNameEn: map[DatabaseTables.exerciseNameEn],
          DatabaseTables.exerciseDescriptionEn:
              map[DatabaseTables.exerciseDescriptionEn],
          DatabaseTables.exercisePostureCues:
              map[DatabaseTables.exercisePostureCues],
          DatabaseTables.exercisePostureCuesEn:
              map[DatabaseTables.exercisePostureCuesEn],
          DatabaseTables.exerciseCommonMistake:
              map[DatabaseTables.exerciseCommonMistake],
          DatabaseTables.exerciseCommonMistakes:
              map[DatabaseTables.exerciseCommonMistakes],
          DatabaseTables.exerciseCommonMistakesEn:
              map[DatabaseTables.exerciseCommonMistakesEn],
        },
        where:
            '${DatabaseTables.exerciseId} = ? AND '
            '${DatabaseTables.exerciseIsCustom} = 0',
        whereArgs: <Object>[exercise.id],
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
    await db.insert(DatabaseTables.userPreferences, <String, Object?>{
      DatabaseTables.prefKey: key,
      DatabaseTables.prefValue: value,
      DatabaseTables.prefUpdatedAt: DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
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
    return getCheckinByDateOn(db, isoDate);
  }

  Future<DailyCheckin?> getCheckinByDateOn(
    DatabaseExecutor executor,
    String isoDate,
  ) async {
    final rows = await executor.query(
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
    return upsertDailyCheckinOn(db, checkin);
  }

  Future<int> upsertDailyCheckinOn(
    DatabaseExecutor executor,
    DailyCheckin checkin,
  ) {
    return executor.insert(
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
    ExerciseEnvironment? environment,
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
    if (environment != null) {
      whereClauses.add('${DatabaseTables.exerciseEnvironment} = ?');
      whereArgs.add(environment.dbValue);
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
          await db.rawQuery('SELECT COUNT(*) FROM ${DatabaseTables.exercises}'),
        ) ??
        0;
  }

  Future<void> upsertExercise(Exercise exercise) async {
    final db = await database;
    await upsertExerciseOn(db, exercise);
  }

  Future<void> upsertExerciseOn(
    DatabaseExecutor executor,
    Exercise exercise,
  ) async {
    final map = exercise.toMap();
    final updated = await executor.update(
      DatabaseTables.exercises,
      map,
      where: '${DatabaseTables.exerciseId} = ?',
      whereArgs: <Object>[exercise.id],
    );
    if (updated == 0) {
      await executor.insert(DatabaseTables.exercises, map);
    }
  }

  Future<List<Exercise>> getCustomExercises() async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.exercises,
      where: '${DatabaseTables.exerciseIsCustom} = 1',
      orderBy: '${DatabaseTables.exerciseName} ASC',
    );
    return rows.map(Exercise.fromMap).toList(growable: false);
  }

  Future<bool> deleteCustomExercise(String id) async {
    final db = await database;
    try {
      final deleted = await db.delete(
        DatabaseTables.exercises,
        where:
            '${DatabaseTables.exerciseId} = ? AND '
            '${DatabaseTables.exerciseIsCustom} = 1',
        whereArgs: <Object>[id],
      );
      return deleted > 0;
    } catch (e, st) {
      logAppError('AppDatabase.deleteCustomExercise', e, st);
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Rutinas y ejercicios por día (`routines`, `routine_exercises`)
  // ---------------------------------------------------------------------------

  Future<List<Routine>> getRoutines() async {
    final db = await database;
    final routineRows = await db.query(
      DatabaseTables.routines,
      orderBy:
          '${DatabaseTables.routineCreatedAt} DESC, ${DatabaseTables.routineId} DESC',
    );
    if (routineRows.isEmpty) {
      return const <Routine>[];
    }

    final exercisesMap = await _loadExerciseLookup(db);
    final exerciseRows = await db.query(
      DatabaseTables.routineExercises,
      orderBy:
          '${DatabaseTables.routineExerciseRoutineId} ASC, '
          '${DatabaseTables.routineExerciseDayIndex} ASC, '
          '${DatabaseTables.routineExerciseOrderIndex} ASC',
    );

    final byRoutineId = <int, List<RoutineExercise>>{};
    for (final row in exerciseRows) {
      final exId = row[DatabaseTables.routineExerciseExerciseId] as String;
      final item = RoutineExercise.fromMap(row, exercise: exercisesMap[exId]);
      final routineId = item.routineId;
      if (routineId != null) {
        byRoutineId.putIfAbsent(routineId, () => <RoutineExercise>[]).add(item);
      }
    }

    return routineRows
        .map((row) {
          final id = row[DatabaseTables.routineId] as int;
          final days = _groupRoutineDays(
            byRoutineId[id] ?? const <RoutineExercise>[],
          );
          return Routine.fromMap(row, days: days);
        })
        .toList(growable: false);
  }

  Future<Routine?> getRoutineById(int id) async {
    final db = await database;
    final routineRows = await db.query(
      DatabaseTables.routines,
      where: '${DatabaseTables.routineId} = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (routineRows.isEmpty) {
      return null;
    }

    final exercisesMap = await _loadExerciseLookup(db);
    final exerciseRows = await db.query(
      DatabaseTables.routineExercises,
      where: '${DatabaseTables.routineExerciseRoutineId} = ?',
      whereArgs: <Object>[id],
      orderBy:
          '${DatabaseTables.routineExerciseDayIndex} ASC, '
          '${DatabaseTables.routineExerciseOrderIndex} ASC',
    );

    final items = exerciseRows
        .map(
          (row) => RoutineExercise.fromMap(
            row,
            exercise:
                exercisesMap[row[DatabaseTables.routineExerciseExerciseId]
                    as String],
          ),
        )
        .toList(growable: false);

    return Routine.fromMap(routineRows.first, days: _groupRoutineDays(items));
  }

  /// Inserta o actualiza una rutina completa con sus días y ejercicios en una transacción.
  Future<int> saveRoutine(Routine routine) async {
    final db = await database;
    return db.transaction((txn) => saveRoutineOn(txn, routine));
  }

  /// Inserta o actualiza una rutina dentro de un [DatabaseExecutor] existente.
  Future<int> saveRoutineOn(DatabaseExecutor executor, Routine routine) async {
    final int routineId;
    if (routine.id == null) {
      routineId = await executor.insert(
        DatabaseTables.routines,
        routine.toMap(),
      );
    } else {
      routineId = routine.id!;
      await executor.update(
        DatabaseTables.routines,
        routine.toMap(),
        where: '${DatabaseTables.routineId} = ?',
        whereArgs: <Object>[routineId],
      );
      await executor.delete(
        DatabaseTables.routineExercises,
        where: '${DatabaseTables.routineExerciseRoutineId} = ?',
        whereArgs: <Object>[routineId],
      );
    }

    final batch = executor.batch();
    for (var d = 0; d < routine.days.length; d++) {
      final day = routine.days[d];
      final dayIndex = d + 1;
      final dayName = day.dayName.trim().isEmpty
          ? 'Día $dayIndex'
          : day.dayName.trim();
      for (var i = 0; i < day.exercises.length; i++) {
        final item = day.exercises[i].copyWith(
          id: null,
          routineId: routineId,
          dayIndex: dayIndex,
          dayName: dayName,
          orderIndex: i,
        );
        final map = item.toMap(overrideRoutineId: routineId)
          ..remove(DatabaseTables.routineExerciseId);
        batch.insert(DatabaseTables.routineExercises, map);
      }
    }
    await batch.commit(noResult: true);
    return routineId;
  }

  Future<void> renameRoutine(int id, String newName) async {
    final db = await database;
    await db.update(
      DatabaseTables.routines,
      <String, Object?>{DatabaseTables.routineName: newName.trim()},
      where: '${DatabaseTables.routineId} = ?',
      whereArgs: <Object>[id],
    );
  }

  /// Reemplaza un ejercicio concreto dentro de un día de rutina guardado.
  Future<void> replaceRoutineExercise({
    required int routineId,
    required int dayIndex,
    required String oldExerciseId,
    required String newExerciseId,
  }) async {
    final db = await database;
    await db.update(
      DatabaseTables.routineExercises,
      <String, Object?>{
        DatabaseTables.routineExerciseExerciseId: newExerciseId,
      },
      where:
          '${DatabaseTables.routineExerciseRoutineId} = ? '
          'AND ${DatabaseTables.routineExerciseDayIndex} = ? '
          'AND ${DatabaseTables.routineExerciseExerciseId} = ?',
      whereArgs: <Object>[routineId, dayIndex, oldExerciseId],
    );
  }

  /// Añade un ejercicio complementario al final de un día concreto de una rutina.
  Future<void> appendRoutineExercise({
    required int routineId,
    required int dayIndex,
    required String dayName,
    required String exerciseId,
    int targetSets = 3,
    String targetReps = '12-15',
    int restSeconds = 60,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(MAX(${DatabaseTables.routineExerciseOrderIndex}), -1) AS max_order
      FROM ${DatabaseTables.routineExercises}
      WHERE ${DatabaseTables.routineExerciseRoutineId} = ?
        AND ${DatabaseTables.routineExerciseDayIndex} = ?
      ''',
      <Object>[routineId, dayIndex],
    );
    final nextOrder = ((rows.first['max_order'] as num?)?.toInt() ?? -1) + 1;
    await db.insert(DatabaseTables.routineExercises, <String, Object?>{
      DatabaseTables.routineExerciseRoutineId: routineId,
      DatabaseTables.routineExerciseDayIndex: dayIndex,
      DatabaseTables.routineExerciseDayName: dayName,
      DatabaseTables.routineExerciseExerciseId: exerciseId,
      DatabaseTables.routineExerciseOrderIndex: nextOrder,
      DatabaseTables.routineExerciseTargetSets: targetSets,
      DatabaseTables.routineExerciseTargetReps: targetReps,
      DatabaseTables.routineExerciseRestSeconds: restSeconds,
    });
  }

  Future<void> deleteRoutine(int id) async {
    final db = await database;
    await db.delete(
      DatabaseTables.routines,
      where: '${DatabaseTables.routineId} = ?',
      whereArgs: <Object>[id],
    );
  }

  Future<Map<String, Exercise>> _loadExerciseLookup(Database db) async {
    final rows = await db.query(DatabaseTables.exercises);
    return <String, Exercise>{
      for (final row in rows)
        row[DatabaseTables.exerciseId] as String: Exercise.fromMap(row),
    };
  }

  List<RoutineDay> _groupRoutineDays(List<RoutineExercise> items) {
    if (items.isEmpty) {
      return const <RoutineDay>[];
    }
    final grouped = <int, List<RoutineExercise>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.dayIndex, () => <RoutineExercise>[]).add(item);
    }
    final sortedKeys = grouped.keys.toList()..sort();
    return sortedKeys
        .map((dayIndex) {
          final dayItems = grouped[dayIndex]!
            ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
          return RoutineDay(
            dayIndex: dayIndex,
            dayName: dayItems.first.dayName,
            exercises: List<RoutineExercise>.unmodifiable(dayItems),
          );
        })
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Sesiones de fuerza y series (`workout_sessions`, `workout_sets`)
  // ---------------------------------------------------------------------------

  /// Guarda una sesión completada y todas sus series en una sola transacción.
  Future<int> saveWorkoutSession(
    WorkoutSession session,
    List<WorkoutSet> sets,
  ) async {
    final db = await database;
    return db.transaction((txn) => saveWorkoutSessionOn(txn, session, sets));
  }

  /// Guarda una sesión y sus series usando un [DatabaseExecutor] existente.
  Future<int> saveWorkoutSessionOn(
    DatabaseExecutor executor,
    WorkoutSession session,
    List<WorkoutSet> sets,
  ) async {
    final sessionMap = session.toMap()..remove(DatabaseTables.workoutSessionId);
    final sessionId = await executor.insert(
      DatabaseTables.workoutSessions,
      sessionMap,
    );

    if (sets.isNotEmpty) {
      final batch = executor.batch();
      for (final set in sets) {
        final setMap = set.toMap(overrideSessionId: sessionId)
          ..remove(DatabaseTables.workoutSetId);
        batch.insert(DatabaseTables.workoutSets, setMap);
      }
      await batch.commit(noResult: true);
    }

    return sessionId;
  }

  Future<List<WorkoutSession>> getRecentWorkoutSessions({
    int limit = 20,
  }) async {
    final db = await database;
    final sessionRows = await db.query(
      DatabaseTables.workoutSessions,
      orderBy:
          '${DatabaseTables.workoutSessionEndedAt} DESC, '
          '${DatabaseTables.workoutSessionId} DESC',
      limit: limit,
    );
    if (sessionRows.isEmpty) {
      return const <WorkoutSession>[];
    }

    final sessionIds = sessionRows
        .map((row) => row[DatabaseTables.workoutSessionId] as int)
        .toList(growable: false);
    final placeholders = List<String>.filled(sessionIds.length, '?').join(',');
    final setRows = await db.query(
      DatabaseTables.workoutSets,
      where: '${DatabaseTables.workoutSetSessionId} IN ($placeholders)',
      whereArgs: sessionIds,
      orderBy:
          '${DatabaseTables.workoutSetSessionId} ASC, '
          '${DatabaseTables.workoutSetNumber} ASC',
    );

    final setsBySession = <int, List<WorkoutSet>>{};
    for (final row in setRows) {
      final item = WorkoutSet.fromMap(row);
      final sid = item.sessionId;
      if (sid != null) {
        setsBySession.putIfAbsent(sid, () => <WorkoutSet>[]).add(item);
      }
    }

    return sessionRows
        .map((row) {
          final sid = row[DatabaseTables.workoutSessionId] as int;
          return WorkoutSession.fromMap(
            row,
            sets: List<WorkoutSet>.unmodifiable(
              setsBySession[sid] ?? const <WorkoutSet>[],
            ),
          );
        })
        .toList(growable: false);
  }

  /// Devuelve las series completadas en la última sesión registrada de un ejercicio
  /// para alimentar el historial fantasma (ghost values).
  Future<List<WorkoutSet>> getLastCompletedSetsForExercise(
    String exerciseId,
  ) async {
    final db = await database;
    final latestSessionRows = await db.rawQuery(
      '''
      SELECT ws.${DatabaseTables.workoutSetSessionId} AS session_id
      FROM ${DatabaseTables.workoutSets} ws
      INNER JOIN ${DatabaseTables.workoutSessions} s
        ON s.${DatabaseTables.workoutSessionId} = ws.${DatabaseTables.workoutSetSessionId}
      WHERE ws.${DatabaseTables.workoutSetExerciseId} = ?
        AND ws.${DatabaseTables.workoutSetIsCompleted} = 1
      ORDER BY s.${DatabaseTables.workoutSessionEndedAt} DESC,
               s.${DatabaseTables.workoutSessionId} DESC
      LIMIT 1
      ''',
      <Object>[exerciseId],
    );

    if (latestSessionRows.isEmpty) {
      return const <WorkoutSet>[];
    }

    final latestSessionId = latestSessionRows.first['session_id'] as int;
    final rows = await db.query(
      DatabaseTables.workoutSets,
      where:
          '${DatabaseTables.workoutSetSessionId} = ? '
          'AND ${DatabaseTables.workoutSetExerciseId} = ? '
          'AND ${DatabaseTables.workoutSetIsCompleted} = 1',
      whereArgs: <Object>[latestSessionId, exerciseId],
      orderBy: '${DatabaseTables.workoutSetNumber} ASC',
    );

    return rows.map(WorkoutSet.fromMap).toList(growable: false);
  }

  /// Devuelve las series completadas de las últimas [limit] sesiones para [exerciseId],
  /// ordenadas de la más reciente a la más antigua (para doble progresión y deload).
  Future<List<List<WorkoutSet>>> getRecentCompletedSessionsForExercise(
    String exerciseId, {
    int limit = 3,
  }) async {
    final db = await database;
    final sessionRows = await db.rawQuery(
      '''
      SELECT DISTINCT ws.${DatabaseTables.workoutSetSessionId} AS session_id,
                      s.${DatabaseTables.workoutSessionEndedAt} AS ended_at
      FROM ${DatabaseTables.workoutSets} ws
      INNER JOIN ${DatabaseTables.workoutSessions} s
        ON s.${DatabaseTables.workoutSessionId} = ws.${DatabaseTables.workoutSetSessionId}
      WHERE ws.${DatabaseTables.workoutSetExerciseId} = ?
        AND ws.${DatabaseTables.workoutSetIsCompleted} = 1
      ORDER BY s.${DatabaseTables.workoutSessionEndedAt} DESC,
               ws.${DatabaseTables.workoutSetSessionId} DESC
      LIMIT ?
      ''',
      <Object>[exerciseId, limit],
    );
    if (sessionRows.isEmpty) {
      return const <List<WorkoutSet>>[];
    }

    final result = <List<WorkoutSet>>[];
    for (final row in sessionRows) {
      final sid = row['session_id'] as int;
      final setsRows = await db.query(
        DatabaseTables.workoutSets,
        where:
            '${DatabaseTables.workoutSetSessionId} = ? '
            'AND ${DatabaseTables.workoutSetExerciseId} = ? '
            'AND ${DatabaseTables.workoutSetIsCompleted} = 1',
        whereArgs: <Object>[sid, exerciseId],
        orderBy: '${DatabaseTables.workoutSetNumber} ASC',
      );
      result.add(setsRows.map(WorkoutSet.fromMap).toList(growable: false));
    }
    return List<List<WorkoutSet>>.unmodifiable(result);
  }

  Future<Map<String, List<WorkoutSet>>> getLastCompletedSetsForExercises(
    Iterable<String> exerciseIds,
  ) async {
    final uniqueIds = exerciseIds.toSet();
    final result = <String, List<WorkoutSet>>{};
    for (final id in uniqueIds) {
      result[id] = await getLastCompletedSetsForExercise(id);
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Sesiones de cardio y caminadora (`cardio_sessions`)
  // ---------------------------------------------------------------------------

  Future<int> saveCardioSession(CardioSession session) async {
    final db = await database;
    return saveCardioSessionOn(db, session);
  }

  Future<int> saveCardioSessionOn(
    DatabaseExecutor executor,
    CardioSession session,
  ) {
    final map = session.toMap()..remove(DatabaseTables.cardioId);
    return executor.insert(DatabaseTables.cardioSessions, map);
  }

  Future<List<CardioSession>> getRecentCardioSessions({int limit = 20}) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.cardioSessions,
      orderBy:
          '${DatabaseTables.cardioCreatedAt} DESC, '
          '${DatabaseTables.cardioId} DESC',
      limit: limit,
    );
    return rows.map(CardioSession.fromMap).toList(growable: false);
  }

  Future<void> deleteCardioSession(int id) async {
    final db = await database;
    await db.delete(
      DatabaseTables.cardioSessions,
      where: '${DatabaseTables.cardioId} = ?',
      whereArgs: <Object>[id],
    );
  }

  // ---------------------------------------------------------------------------
  // Movilidad postural (`mobility_routines`, `mobility_steps`, `mobility_logs`)
  // ---------------------------------------------------------------------------

  Future<List<MobilityRoutine>> getMobilityRoutines({
    MobilityCategory? category,
  }) async {
    final db = await database;
    final routineRows = await db.query(
      DatabaseTables.mobilityRoutines,
      where: category != null
          ? '${DatabaseTables.mobilityRoutineCategory} = ?'
          : null,
      whereArgs: category != null ? <Object>[category.dbValue] : null,
      orderBy: '${DatabaseTables.mobilityRoutineEstimatedMinutes} ASC',
    );
    if (routineRows.isEmpty) {
      return const <MobilityRoutine>[];
    }

    final stepRows = await db.query(
      DatabaseTables.mobilitySteps,
      orderBy:
          '${DatabaseTables.mobilityStepRoutineId} ASC, '
          '${DatabaseTables.mobilityStepOrderIndex} ASC',
    );

    final stepsByRoutine = <String, List<MobilityStep>>{};
    for (final row in stepRows) {
      final step = MobilityStep.fromMap(row);
      stepsByRoutine
          .putIfAbsent(step.routineId, () => <MobilityStep>[])
          .add(step);
    }

    return routineRows
        .map((row) {
          final id = row[DatabaseTables.mobilityRoutineId] as String;
          return MobilityRoutine.fromMap(
            row,
            steps: List<MobilityStep>.unmodifiable(
              stepsByRoutine[id] ?? const <MobilityStep>[],
            ),
          );
        })
        .toList(growable: false);
  }

  Future<int> saveMobilityLog(MobilityLog log) async {
    final db = await database;
    final map = log.toMap()..remove(DatabaseTables.mobilityLogId);
    return db.insert(DatabaseTables.mobilityLogs, map);
  }

  Future<List<MobilityLog>> getRecentMobilityLogs({int limit = 20}) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.mobilityLogs,
      orderBy:
          '${DatabaseTables.mobilityLogCompletedAt} DESC, '
          '${DatabaseTables.mobilityLogId} DESC',
      limit: limit,
    );
    return rows.map(MobilityLog.fromMap).toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Mesociclos y periodización (`mesocycles` - v1.4)
  // ---------------------------------------------------------------------------

  Future<Mesocycle?> getActiveMesocycle() async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.mesocycles,
      where: '${DatabaseTables.mesocycleIsActive} = 1',
      orderBy: '${DatabaseTables.mesocycleId} DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Mesocycle.fromMap(rows.first);
  }

  Future<List<Mesocycle>> getMesocycles() async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.mesocycles,
      orderBy:
          '${DatabaseTables.mesocycleIsActive} DESC, '
          '${DatabaseTables.mesocycleId} DESC',
    );
    return rows.map(Mesocycle.fromMap).toList(growable: false);
  }

  Future<int> saveMesocycle(Mesocycle mesocycle) async {
    final db = await database;
    return db.transaction((txn) => saveMesocycleOn(txn, mesocycle));
  }

  Future<int> saveMesocycleOn(
    DatabaseExecutor executor,
    Mesocycle mesocycle,
  ) async {
    if (mesocycle.isActive) {
      await executor.update(
        DatabaseTables.mesocycles,
        <String, Object?>{DatabaseTables.mesocycleIsActive: 0},
        where: mesocycle.id != null
            ? '${DatabaseTables.mesocycleId} != ?'
            : null,
        whereArgs: mesocycle.id != null ? <Object>[mesocycle.id!] : null,
      );
    }

    if (mesocycle.id == null) {
      final map = mesocycle.toMap()..remove(DatabaseTables.mesocycleId);
      return executor.insert(DatabaseTables.mesocycles, map);
    }

    await executor.update(
      DatabaseTables.mesocycles,
      mesocycle.toMap(),
      where: '${DatabaseTables.mesocycleId} = ?',
      whereArgs: <Object>[mesocycle.id!],
    );
    return mesocycle.id!;
  }

  Future<void> deleteMesocycle(int id) async {
    final db = await database;
    await db.delete(
      DatabaseTables.mesocycles,
      where: '${DatabaseTables.mesocycleId} = ?',
      whereArgs: <Object>[id],
    );
  }

  // ---------------------------------------------------------------------------
  // Borrador persistente de sesión activa (`active_workout_drafts` - v8)
  // ---------------------------------------------------------------------------

  Future<void> saveActiveWorkoutDraft(ActiveWorkoutDraft draft) async {
    final db = await database;
    await db.insert(DatabaseTables.activeWorkoutDrafts, <String, Object?>{
      DatabaseTables.draftId: 1,
      DatabaseTables.draftRoutineId: draft.routineId,
      DatabaseTables.draftRoutineDayName: draft.routineDayName,
      DatabaseTables.draftStartedAt: draft.startedAt.toIso8601String(),
      DatabaseTables.draftUpdatedAt: draft.updatedAt.toIso8601String(),
      DatabaseTables.draftNotes: draft.notes,
      DatabaseTables.draftPayloadJson: draft.encodePayload(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<ActiveWorkoutDraft?> getActiveWorkoutDraft() async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.activeWorkoutDrafts,
      where: '${DatabaseTables.draftId} = 1',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final payload = ActiveWorkoutDraft.decodePayload(
      (row[DatabaseTables.draftPayloadJson] as String?) ?? '{}',
    );
    return ActiveWorkoutDraft(
      routineId: (row[DatabaseTables.draftRoutineId] as num?)?.toInt(),
      routineDayIndex: payload.routineDayIndex,
      routineDayName:
          (row[DatabaseTables.draftRoutineDayName] as String?) ?? '',
      startedAt:
          DateTime.tryParse(
            (row[DatabaseTables.draftStartedAt] as String?) ?? '',
          ) ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(
            (row[DatabaseTables.draftUpdatedAt] as String?) ?? '',
          ) ??
          DateTime.now(),
      notes: row[DatabaseTables.draftNotes] as String?,
      entries: payload.entries,
    );
  }

  Future<void> clearActiveWorkoutDraft() async {
    final db = await database;
    await db.delete(
      DatabaseTables.activeWorkoutDrafts,
      where: '${DatabaseTables.draftId} = 1',
    );
  }

  // ---------------------------------------------------------------------------
  // Medidas corporales (`body_measurements` - v11)
  // ---------------------------------------------------------------------------

  Future<int> saveBodyMeasurement(BodyMeasurement measurement) async {
    final db = await database;
    return saveBodyMeasurementOn(db, measurement);
  }

  Future<int> saveBodyMeasurementOn(
    DatabaseExecutor executor,
    BodyMeasurement measurement,
  ) {
    final map = measurement.toMap()..remove(DatabaseTables.bodyMeasurementId);
    return executor.insert(DatabaseTables.bodyMeasurements, map);
  }

  Future<List<BodyMeasurement>> getBodyMeasurements({int limit = 500}) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.bodyMeasurements,
      orderBy:
          '${DatabaseTables.bodyMeasurementRecordedAt} DESC, '
          '${DatabaseTables.bodyMeasurementId} DESC',
      limit: limit,
    );
    return rows.map(BodyMeasurement.fromMap).toList(growable: false);
  }

  Future<void> deleteBodyMeasurement(int id) async {
    final db = await database;
    await db.delete(
      DatabaseTables.bodyMeasurements,
      where: '${DatabaseTables.bodyMeasurementId} = ?',
      whereArgs: <Object>[id],
    );
  }

  // ---------------------------------------------------------------------------
  // Fotos privadas de progreso (`progress_photos` - v11)
  // ---------------------------------------------------------------------------

  Future<int> saveProgressPhoto(ProgressPhoto photo) async {
    final db = await database;
    final map = photo.toMap()..remove(DatabaseTables.progressPhotoId);
    return db.insert(DatabaseTables.progressPhotos, map);
  }

  Future<List<ProgressPhoto>> getProgressPhotos({
    ProgressPhotoAngle? angle,
    int limit = 500,
  }) async {
    final db = await database;
    final rows = await db.query(
      DatabaseTables.progressPhotos,
      where: angle != null ? '${DatabaseTables.progressPhotoAngle} = ?' : null,
      whereArgs: angle != null ? <Object>[angle.dbValue] : null,
      orderBy:
          '${DatabaseTables.progressPhotoRecordedAt} DESC, '
          '${DatabaseTables.progressPhotoId} DESC',
      limit: limit,
    );
    return rows.map(ProgressPhoto.fromMap).toList(growable: false);
  }

  Future<void> deleteProgressPhoto(int id) async {
    final db = await database;
    await db.delete(
      DatabaseTables.progressPhotos,
      where: '${DatabaseTables.progressPhotoId} = ?',
      whereArgs: <Object>[id],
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
