import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/database_tables.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/features/mobility/data/mobility_seed.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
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

  test('auto-seeds exercises table on first open and filters properly', () async {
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
  });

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
    expect(
      mutated.days.first.exercises.last.exerciseId,
      'cable_face_pull',
    );

    await db.deleteRoutine(routineId);
    expect(await db.getRoutines(), isEmpty);
  });

  test('saves workout sessions and queries latest ghost history in SQLite v4', () async {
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
  });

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

  test('auto-seeds mobility routines and logs completions in SQLite v5', () async {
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
  });
}
