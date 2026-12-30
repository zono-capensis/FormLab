import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/database_tables.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/features/mobility/data/mobility_seed.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/progress/domain/body_measurement.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    db = AppDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('stores, reads, updates and removes user_preferences', () async {
    expect(await db.getPreference(PreferenceKeys.themeMode), isNull);

    await db.setPreference(PreferenceKeys.themeMode, 'dark');
    expect(await db.getPreference(PreferenceKeys.themeMode), 'dark');

    await db.setPreference(PreferenceKeys.themeMode, 'light');
    expect(await db.getPreference(PreferenceKeys.themeMode), 'light');

    await db.removePreference(PreferenceKeys.themeMode);
    expect(await db.getPreference(PreferenceKeys.themeMode), isNull);
  });

  test('upserts and queries daily_checkins ordered by date', () async {
    final now = DateTime.utc(2026, 12, 18, 8, 0);
    final checkin = DailyCheckin(
      checkinDate: '2026-12-18',
      sleepHours: 7.5,
      sleepQuality: 4,
      energyLevel: 4,
      stressLevel: 2,
      sorenessLevel: 2,
      soreMuscles: const <String>['Zona lumbar'],
      readinessScore: 82,
      readinessStatus: ReadinessLevel.optimal,
      notes: 'Buen descanso',
      createdAt: now,
      updatedAt: now,
    );

    await db.upsertDailyCheckin(checkin);

    final loaded = await db.getCheckinByDate('2026-12-18');
    expect(loaded, isNotNull);
    expect(loaded!.sleepHours, 7.5);
    expect(loaded.sleepQuality, 4);
    expect(loaded.energyLevel, 4);
    expect(loaded.stressLevel, 2);
    expect(loaded.soreMuscles, const <String>['Zona lumbar']);
    expect(loaded.readinessScore, 82);
    expect(loaded.readinessStatus, ReadinessLevel.optimal);

    final recent = await db.getRecentCheckins();
    expect(recent, hasLength(1));
    expect(recent.first.checkinDate, '2026-12-18');
  });

  test(
    'auto-seeds exercises table on first open and filters properly',
    () async {
      final total = await db.countExercises();
      expect(total, initialExerciseSeed.length);
      expect(total, greaterThanOrEqualTo(25));

      final chestExercises = await db.getExercises(
        primaryMuscle: MuscleGroup.chest,
      );
      expect(chestExercises, isNotEmpty);
      expect(
        chestExercises.every((e) => e.primaryMuscle == MuscleGroup.chest),
        isTrue,
      );

      final cableBackExercises = await db.getExercises(
        primaryMuscle: MuscleGroup.back,
        equipment: EquipmentType.cable,
      );
      expect(cableBackExercises, isNotEmpty);
      expect(
        cableBackExercises.every(
          (e) =>
              e.primaryMuscle == MuscleGroup.back &&
              e.equipment == EquipmentType.cable,
        ),
        isTrue,
      );

      final bench = await db.getExerciseById('barbell_bench_press');
      expect(bench, isNotNull);
      expect(bench!.postureCues.length, greaterThanOrEqualTo(3));
      expect(bench.commonMistake, isNotEmpty);
      expect(bench.secondaryMuscles, isNotEmpty);
    },
  );

  test('ExerciseRepository performs accent-insensitive search', () async {
    final repository = ExerciseRepository(database: db);

    final bicepsResults = await repository.getExercises(query: 'biceps');
    expect(bicepsResults, isNotEmpty);
    expect(
      bicepsResults.any((e) => e.id == 'alternating_dumbbell_curl'),
      isTrue,
    );

    final filtered = await repository.getExercises(
      query: 'press',
      primaryMuscle: MuscleGroup.shoulders,
      equipment: EquipmentType.barbell,
    );
    expect(filtered, hasLength(1));
    expect(filtered.first.id, 'barbell_overhead_press');
  });

  test('saves, hydrates, renames and deletes routines in SQLite v3', () async {
    const generator = RoutineGeneratorService();
    final catalog = await db.getExercises();
    final generated = generator.generate(
      catalog: catalog,
      config: const RoutineGeneratorConfig(
        daysPerWeek: 4,
        estimatedMinutes: 60,
        goal: RoutineGoal.hypertrophy,
        equipmentOptions: <GeneratorEquipmentOption>{
          GeneratorEquipmentOption.fullGym,
        },
      ),
    );

    final routineId = await db.saveRoutine(generated);
    expect(routineId, greaterThan(0));

    final routines = await db.getRoutines();
    expect(routines, hasLength(1));
    expect(routines.first.days, hasLength(4));
    expect(routines.first.days.first.exercises.first.exercise, isNotNull);

    await db.renameRoutine(routineId, 'Torso Pierna Verano');
    final renamed = await db.getRoutineById(routineId);
    expect(renamed?.name, 'Torso Pierna Verano');

    final firstExerciseId = renamed!.days.first.exercises.first.exerciseId;
    await db.replaceRoutineExercise(
      routineId: routineId,
      dayIndex: 1,
      oldExerciseId: firstExerciseId,
      newExerciseId: 'machine_chest_press',
    );
    await db.appendRoutineExercise(
      routineId: routineId,
      dayIndex: 1,
      dayName: renamed.days.first.dayName,
      exerciseId: 'cable_face_pull',
    );
    final mutated = await db.getRoutineById(routineId);
    expect(
      mutated!.days.first.exercises.first.exerciseId,
      'machine_chest_press',
    );
    expect(mutated.days.first.exercises.last.exerciseId, 'cable_face_pull');

    await db.deleteRoutine(routineId);
    expect(await db.getRoutines(), isEmpty);
  });

  test(
    'saves workout sessions and queries latest ghost history in SQLite v4',
    () async {
      final firstStart = DateTime.utc(2026, 12, 10, 10, 0);
      final firstEnd = DateTime.utc(2026, 12, 10, 10, 45);
      await db.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Torso A',
          startedAt: firstStart,
          endedAt: firstEnd,
          durationSeconds: 2700,
          totalVolume: 1200,
          estimatedCalories: 260,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 50,
            reps: 10,
            isCompleted: true,
            completedAt: firstStart.add(const Duration(minutes: 5)),
          ),
        ],
      );

      final secondStart = DateTime.utc(2026, 12, 17, 10, 0);
      final secondEnd = DateTime.utc(2026, 12, 17, 10, 50);
      await db.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Torso A',
          startedAt: secondStart,
          endedAt: secondEnd,
          durationSeconds: 3000,
          totalVolume: 1800,
          estimatedCalories: 290,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 60,
            reps: 8,
            isCompleted: true,
            completedAt: secondStart.add(const Duration(minutes: 5)),
          ),
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 2,
            weightKg: 60,
            reps: 7,
            isCompleted: true,
            completedAt: secondStart.add(const Duration(minutes: 8)),
          ),
        ],
      );

      final ghostSets = await db.getLastCompletedSetsForExercise(
        'barbell_bench_press',
      );
      expect(ghostSets, hasLength(2));
      expect(ghostSets[0].weightKg, 60);
      expect(ghostSets[0].reps, 8);
      expect(ghostSets[1].reps, 7);

      final recent = await db.getRecentWorkoutSessions();
      expect(recent, hasLength(2));
      expect(recent.first.totalVolume, 1800);
    },
  );

  test('saves, lists and deletes cardio sessions in SQLite v4', () async {
    final id = await db.saveCardioSession(
      CardioSession(
        type: CardioType.treadmill,
        durationMinutes: 30,
        inclinePercent: 8.0,
        speedKmh: 5.0,
        distanceKm: 2.5,
        steps: 3400,
        estimatedCalories: 285,
        notes: 'Caminata inclinada',
        createdAt: DateTime.utc(2026, 12, 18, 9, 0),
      ),
    );
    expect(id, greaterThan(0));

    final list = await db.getRecentCardioSessions();
    expect(list, hasLength(1));
    expect(list.first.type, CardioType.treadmill);
    expect(list.first.inclinePercent, 8.0);

    await db.deleteCardioSession(id);
    expect(await db.getRecentCardioSessions(), isEmpty);
  });

  test(
    'auto-seeds mobility routines and logs completions in SQLite v5',
    () async {
      final routines = await db.getMobilityRoutines();
      expect(routines, hasLength(initialMobilitySeed.length));
      expect(routines.first.steps, isNotEmpty);

      final hipRoutines = await db.getMobilityRoutines(
        category: MobilityCategory.hips,
      );
      expect(hipRoutines, hasLength(1));
      expect(hipRoutines.first.id, 'hips_flexors_mobility');

      final logId = await db.saveMobilityLog(
        MobilityLog(
          routineId: 'desk_neck_traps',
          durationSeconds: 300,
          completedAt: DateTime.utc(2026, 12, 18, 16, 0),
        ),
      );
      expect(logId, greaterThan(0));

      final logs = await db.getRecentMobilityLogs();
      expect(logs, hasLength(1));
      expect(logs.first.routineId, 'desk_neck_traps');
      expect(logs.first.durationSeconds, 300);
    },
  );

  group('SQLite schema migrations (_onUpgrade)', () {
    test(
      'upgrades legacy v1 database to current version without data loss',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'formlab_mig_v1_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final dbPath = p.join(tempDir.path, 'legacy_v1.db');

        final legacyDb = await databaseFactoryFfi.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (rawDb, version) async {
              await rawDb.execute(DatabaseTables.createUserPreferencesTable);
              await rawDb.execute('''
              CREATE TABLE ${DatabaseTables.dailyCheckins} (
                ${DatabaseTables.checkinId} INTEGER PRIMARY KEY AUTOINCREMENT,
                ${DatabaseTables.checkinDate} TEXT NOT NULL UNIQUE,
                ${DatabaseTables.checkinSleepHours} REAL,
                ${DatabaseTables.checkinEnergyLevel} INTEGER,
                ${DatabaseTables.checkinSorenessLevel} INTEGER,
                ${DatabaseTables.checkinReadinessStatus} TEXT NOT NULL DEFAULT 'pending',
                ${DatabaseTables.checkinNotes} TEXT,
                ${DatabaseTables.checkinCreatedAt} TEXT NOT NULL,
                ${DatabaseTables.checkinUpdatedAt} TEXT NOT NULL
              )
            ''');
              await rawDb.insert(
                DatabaseTables.userPreferences,
                <String, Object?>{
                  DatabaseTables.prefKey: PreferenceKeys.themeMode,
                  DatabaseTables.prefValue: 'dark',
                  DatabaseTables.prefUpdatedAt: '2026-01-01T08:00:00.000Z',
                },
              );
              await rawDb.insert(
                DatabaseTables.dailyCheckins,
                <String, Object?>{
                  DatabaseTables.checkinDate: '2026-01-01',
                  DatabaseTables.checkinSleepHours: 8.0,
                  DatabaseTables.checkinEnergyLevel: 4,
                  DatabaseTables.checkinSorenessLevel: 2,
                  DatabaseTables.checkinReadinessStatus: 'green',
                  DatabaseTables.checkinNotes: 'Migrated from v1',
                  DatabaseTables.checkinCreatedAt: '2026-01-01T08:00:00.000Z',
                  DatabaseTables.checkinUpdatedAt: '2026-01-01T08:00:00.000Z',
                },
              );
            },
          ),
        );
        await legacyDb.close();

        final upgradedDb = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: dbPath,
        );
        addTearDown(upgradedDb.close);

        final raw = await upgradedDb.database;
        expect(await raw.getVersion(), DatabaseTables.databaseVersion);

        expect(
          await upgradedDb.getPreference(PreferenceKeys.themeMode),
          'dark',
        );
        final checkin = await upgradedDb.getCheckinByDate('2026-01-01');
        expect(checkin, isNotNull);
        expect(checkin!.sleepHours, 8.0);
        expect(checkin.notes, 'Migrated from v1');
        expect(await upgradedDb.countExercises(), initialExerciseSeed.length);
        expect(
          await upgradedDb.getMobilityRoutines(),
          hasLength(initialMobilitySeed.length),
        );
      },
    );

    test('upgrades legacy v4 database to current version preserving routines, sessions and sets', () async {
      final tempDir = await Directory.systemTemp.createTemp('formlab_mig_v4_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = p.join(tempDir.path, 'legacy_v4.db');

      final legacyDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (rawDb, version) async {
            await rawDb.execute(DatabaseTables.createUserPreferencesTable);
            await rawDb.execute('''
              CREATE TABLE ${DatabaseTables.dailyCheckins} (
                ${DatabaseTables.checkinId} INTEGER PRIMARY KEY AUTOINCREMENT,
                ${DatabaseTables.checkinDate} TEXT NOT NULL UNIQUE,
                ${DatabaseTables.checkinSleepHours} REAL,
                ${DatabaseTables.checkinEnergyLevel} INTEGER,
                ${DatabaseTables.checkinSorenessLevel} INTEGER,
                ${DatabaseTables.checkinReadinessStatus} TEXT NOT NULL DEFAULT 'pending',
                ${DatabaseTables.checkinNotes} TEXT,
                ${DatabaseTables.checkinCreatedAt} TEXT NOT NULL,
                ${DatabaseTables.checkinUpdatedAt} TEXT NOT NULL
              )
            ''');
            await rawDb.execute('''
              CREATE TABLE ${DatabaseTables.exercises} (
                ${DatabaseTables.exerciseId} TEXT PRIMARY KEY,
                ${DatabaseTables.exerciseName} TEXT NOT NULL,
                ${DatabaseTables.exerciseDescription} TEXT NOT NULL,
                ${DatabaseTables.exercisePrimaryMuscle} TEXT NOT NULL,
                ${DatabaseTables.exerciseSecondaryMuscles} TEXT NOT NULL,
                ${DatabaseTables.exerciseMovementPattern} TEXT NOT NULL,
                ${DatabaseTables.exerciseEquipment} TEXT NOT NULL,
                ${DatabaseTables.exerciseFatigueLevel} TEXT NOT NULL,
                ${DatabaseTables.exerciseJointFriendlyTags} TEXT NOT NULL,
                ${DatabaseTables.exercisePostureCues} TEXT NOT NULL,
                ${DatabaseTables.exerciseCommonMistake} TEXT NOT NULL,
                ${DatabaseTables.exerciseMediaAsset} TEXT,
                ${DatabaseTables.exerciseVideoUrl} TEXT
              )
            ''');
            await rawDb.execute(DatabaseTables.createRoutinesTable);
            await rawDb.execute('''
              CREATE TABLE ${DatabaseTables.routineExercises} (
                ${DatabaseTables.routineExerciseId} INTEGER PRIMARY KEY AUTOINCREMENT,
                ${DatabaseTables.routineExerciseRoutineId} INTEGER NOT NULL,
                ${DatabaseTables.routineExerciseDayIndex} INTEGER NOT NULL,
                ${DatabaseTables.routineExerciseDayName} TEXT NOT NULL,
                ${DatabaseTables.routineExerciseExerciseId} TEXT NOT NULL,
                ${DatabaseTables.routineExerciseOrderIndex} INTEGER NOT NULL,
                ${DatabaseTables.routineExerciseTargetSets} INTEGER NOT NULL,
                ${DatabaseTables.routineExerciseTargetReps} TEXT NOT NULL,
                ${DatabaseTables.routineExerciseRestSeconds} INTEGER NOT NULL
              )
            ''');
            await rawDb.execute(DatabaseTables.createWorkoutSessionsTable);
            await rawDb.execute('''
              CREATE TABLE ${DatabaseTables.workoutSets} (
                ${DatabaseTables.workoutSetId} INTEGER PRIMARY KEY AUTOINCREMENT,
                ${DatabaseTables.workoutSetSessionId} INTEGER NOT NULL,
                ${DatabaseTables.workoutSetExerciseId} TEXT NOT NULL,
                ${DatabaseTables.workoutSetNumber} INTEGER NOT NULL,
                ${DatabaseTables.workoutSetWeightKg} REAL NOT NULL,
                ${DatabaseTables.workoutSetReps} INTEGER NOT NULL,
                ${DatabaseTables.workoutSetIsCompleted} INTEGER NOT NULL DEFAULT 1,
                ${DatabaseTables.workoutSetCompletedAt} TEXT
              )
            ''');
            await rawDb.execute(DatabaseTables.createCardioSessionsTable);

            await rawDb.insert(DatabaseTables.exercises, <String, Object?>{
              DatabaseTables.exerciseId: 'barbell_bench_press',
              DatabaseTables.exerciseName: 'Press de banca',
              DatabaseTables.exerciseDescription: 'Empuje horizontal',
              DatabaseTables.exercisePrimaryMuscle: 'chest',
              DatabaseTables.exerciseSecondaryMuscles: '["Tríceps"]',
              DatabaseTables.exerciseMovementPattern: 'horizontal_push',
              DatabaseTables.exerciseEquipment: 'barbell',
              DatabaseTables.exerciseFatigueLevel: 'high',
              DatabaseTables.exerciseJointFriendlyTags: '[]',
              DatabaseTables.exercisePostureCues: '["Escápulas retraídas"]',
              DatabaseTables.exerciseCommonMistake: 'Rebotar la barra.',
            });
            final routineId = await rawDb.insert(
              DatabaseTables.routines,
              <String, Object?>{
                DatabaseTables.routineName: 'Rutina Legada v4',
                DatabaseTables.routineDescription: 'Datos previos',
                DatabaseTables.routineGoal: 'hypertrophy',
                DatabaseTables.routineDaysPerWeek: 3,
                DatabaseTables.routineEstimatedMinutes: 50,
                DatabaseTables.routineIsGenerated: 0,
                DatabaseTables.routineCreatedAt: '2026-02-01T10:00:00.000Z',
              },
            );
            await rawDb.insert(
              DatabaseTables.routineExercises,
              <String, Object?>{
                DatabaseTables.routineExerciseRoutineId: routineId,
                DatabaseTables.routineExerciseDayIndex: 1,
                DatabaseTables.routineExerciseDayName: 'Empuje',
                DatabaseTables.routineExerciseExerciseId: 'barbell_bench_press',
                DatabaseTables.routineExerciseOrderIndex: 0,
                DatabaseTables.routineExerciseTargetSets: 4,
                DatabaseTables.routineExerciseTargetReps: '6-8',
                DatabaseTables.routineExerciseRestSeconds: 120,
              },
            );
            final sessionId = await rawDb.insert(
              DatabaseTables.workoutSessions,
              <String, Object?>{
                DatabaseTables.workoutSessionRoutineId: routineId,
                DatabaseTables.workoutSessionRoutineDayName: 'Empuje',
                DatabaseTables.workoutSessionStartedAt:
                    '2026-02-02T10:00:00.000Z',
                DatabaseTables.workoutSessionEndedAt:
                    '2026-02-02T10:45:00.000Z',
                DatabaseTables.workoutSessionDurationSeconds: 2700,
                DatabaseTables.workoutSessionTotalVolume: 1600.0,
                DatabaseTables.workoutSessionEstimatedCalories: 280,
              },
            );
            await rawDb.insert(DatabaseTables.workoutSets, <String, Object?>{
              DatabaseTables.workoutSetSessionId: sessionId,
              DatabaseTables.workoutSetExerciseId: 'barbell_bench_press',
              DatabaseTables.workoutSetNumber: 1,
              DatabaseTables.workoutSetWeightKg: 80.0,
              DatabaseTables.workoutSetReps: 8,
              DatabaseTables.workoutSetIsCompleted: 1,
              DatabaseTables.workoutSetCompletedAt: '2026-02-02T10:10:00.000Z',
            });
          },
        ),
      );
      await legacyDb.close();

      final upgradedDb = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(upgradedDb.close);

      final raw = await upgradedDb.database;
      expect(await raw.getVersion(), DatabaseTables.databaseVersion);

      final routines = await upgradedDb.getRoutines();
      expect(routines, hasLength(1));
      expect(routines.first.name, 'Rutina Legada v4');
      expect(routines.first.days.first.exercises.first.targetSets, 4);

      final sessions = await upgradedDb.getRecentWorkoutSessions();
      expect(sessions, hasLength(1));
      expect(sessions.first.sets, hasLength(1));
      expect(sessions.first.sets.first.weightKg, 80.0);
      expect(sessions.first.sets.first.setType, WorkoutSetType.normal);

      final bench = await upgradedDb.getExerciseById('barbell_bench_press');
      expect(bench, isNotNull);
      expect(bench!.isCustom, isFalse);
      expect(bench.impactLevel, ImpactLevel.medium);
      expect(bench.environment, ExerciseEnvironment.gym);
    });

    test('rethrows non-duplicate SQLite errors during _onUpgrade instead of silently advancing version', () async {
      final tempDir = await Directory.systemTemp.createTemp('formlab_mig_err_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = p.join(tempDir.path, 'corrupt_v4.db');

      // Intentionally omit `daily_checkins` in a v4 DB so ALTER TABLE fails
      // with "no such table" (NOT "duplicate column name").
      final brokenDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (rawDb, version) async {
            await rawDb.execute(DatabaseTables.createUserPreferencesTable);
          },
        ),
      );
      await brokenDb.close();

      final upgradedDb = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(upgradedDb.close);

      await expectLater(upgradedDb.database, throwsA(isA<DatabaseException>()));

      // Verify SQLite rolled back the failed migration and kept version 4.
      final verifyDb = await databaseFactoryFfi.openDatabase(dbPath);
      addTearDown(verifyDb.close);
      expect(await verifyDb.getVersion(), 4);
    });

    test('upgrades v10 database to v11 adding body_measurements and progress_photos without data loss', () async {
      final tempDir = await Directory.systemTemp.createTemp('formlab_mig_v10_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = p.join(tempDir.path, 'legacy_v10.db');

      final v10Db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 10,
          onCreate: (rawDb, version) async {
            await rawDb.execute(DatabaseTables.createUserPreferencesTable);
            await rawDb.execute(DatabaseTables.createDailyCheckinsTable);
            await rawDb.execute(DatabaseTables.createExercisesTable);
            await rawDb.execute(DatabaseTables.createRoutinesTable);
            await rawDb.execute(DatabaseTables.createRoutineExercisesTable);
            await rawDb.execute(DatabaseTables.createWorkoutSessionsTable);
            await rawDb.execute(DatabaseTables.createWorkoutSetsTable);
            await rawDb.execute(DatabaseTables.createCardioSessionsTable);
            await rawDb.execute(DatabaseTables.createMobilityRoutinesTable);
            await rawDb.execute(DatabaseTables.createMobilityStepsTable);
            await rawDb.execute(DatabaseTables.createMobilityLogsTable);
            await rawDb.execute(DatabaseTables.createMesocyclesTable);
            await rawDb.execute(DatabaseTables.createActiveWorkoutDraftsTable);

            await rawDb.insert(
              DatabaseTables.userPreferences,
              <String, Object?>{
                DatabaseTables.prefKey: PreferenceKeys.weightUnit,
                DatabaseTables.prefValue: 'lb',
                DatabaseTables.prefUpdatedAt: '2026-12-28T08:00:00.000Z',
              },
            );
          },
        ),
      );
      await v10Db.close();

      final upgradedDb = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(upgradedDb.close);

      final raw = await upgradedDb.database;
      expect(await raw.getVersion(), DatabaseTables.databaseVersion);
      expect(await upgradedDb.getPreference(PreferenceKeys.weightUnit), 'lb');

      final measurementId = await upgradedDb.saveBodyMeasurement(
        BodyMeasurement(
          recordedAt: DateTime.utc(2026, 12, 30, 8, 0),
          weightKg: 76.4,
          waistCm: 81.5,
          notes: 'En ayunas',
        ),
      );
      expect(measurementId, greaterThan(0));
      final measurements = await upgradedDb.getBodyMeasurements();
      expect(measurements, hasLength(1));
      expect(measurements.first.weightKg, 76.4);
      expect(measurements.first.waistCm, 81.5);

      final photoId = await upgradedDb.saveProgressPhoto(
        ProgressPhoto(
          recordedAt: DateTime.utc(2026, 12, 30, 8, 5),
          angle: ProgressPhotoAngle.front,
          localPath: '/private/app/docs/photo_front.jpg',
        ),
      );
      expect(photoId, greaterThan(0));
      final photos = await upgradedDb.getProgressPhotos(
        angle: ProgressPhotoAngle.front,
      );
      expect(photos, hasLength(1));
      expect(photos.first.localPath, '/private/app/docs/photo_front.jpg');
    });
  });
}
