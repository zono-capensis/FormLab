import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/database_tables.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';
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
      energyLevel: 4,
      sorenessLevel: 2,
      readinessStatus: ReadinessLevel.optimal,
      notes: 'Buen descanso',
      createdAt: now,
      updatedAt: now,
    );

    await db.upsertDailyCheckin(checkin);

    final loaded = await db.getCheckinByDate('2026-12-18');
    expect(loaded, isNotNull);
    expect(loaded!.sleepHours, 7.5);
    expect(loaded.energyLevel, 4);
    expect(loaded.sorenessLevel, 2);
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

    await db.deleteRoutine(routineId);
    expect(await db.getRoutines(), isEmpty);
  });
}
