import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/routine.dart';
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

  group('RoutineRepository & AppDatabase routine persistence', () {
    test('creates, reads, updates exercises and deletes a custom routine via RoutineRepository', () async {
      final repo = RoutineRepository(database: db);
      final now = DateTime.utc(2026, 12, 20, 12, 0);

      final routine = Routine(
        name: 'Fuerza 3 Días',
        description: 'Rutina base de prueba',
        goal: RoutineGoal.strength,
        daysPerWeek: 2,
        estimatedMinutes: 45,
        isGenerated: false,
        createdAt: now,
        days: <RoutineDay>[
          const RoutineDay(
            dayIndex: 1,
            dayName: 'Torso A',
            exercises: <RoutineExercise>[
              RoutineExercise(
                dayIndex: 1,
                dayName: 'Torso A',
                exerciseId: 'barbell_bench_press',
                orderIndex: 0,
                targetSets: 4,
                targetReps: '5-6',
                restSeconds: 150,
              ),
              RoutineExercise(
                dayIndex: 1,
                dayName: 'Torso A',
                exerciseId: 'barbell_bent_over_row',
                orderIndex: 1,
                targetSets: 4,
                targetReps: '6-8',
                restSeconds: 120,
              ),
            ],
          ),
          const RoutineDay(
            dayIndex: 2,
            dayName: 'Pierna A',
            exercises: <RoutineExercise>[
              RoutineExercise(
                dayIndex: 2,
                dayName: 'Pierna A',
                exerciseId: 'barbell_back_squat',
                orderIndex: 0,
                targetSets: 4,
                targetReps: '5',
                restSeconds: 180,
              ),
            ],
          ),
        ],
      );

      final savedId = await repo.saveRoutine(routine);
      expect(savedId, greaterThan(0));

      final loaded = await repo.getRoutineById(savedId);
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Fuerza 3 Días');
      expect(loaded.days, hasLength(2));
      expect(loaded.days[0].exercises, hasLength(2));
      expect(loaded.days[0].exercises[0].exercise?.id, 'barbell_bench_press');
      expect(loaded.days[0].exercises[0].targetSets, 4);
      expect(loaded.days[0].exercises[0].targetReps, '5-6');

      final replacement = initialExerciseSeed.firstWhere(
        (e) => e.id == 'incline_dumbbell_press',
      );
      final complementary = initialExerciseSeed.firstWhere(
        (e) => e.id == 'cable_face_pull',
      );

      await repo.replaceRoutineExercise(
        routineId: savedId,
        dayIndex: 1,
        oldExerciseId: 'barbell_bench_press',
        newExercise: replacement,
      );
      await repo.appendRoutineExercise(
        routineId: savedId,
        dayIndex: 1,
        dayName: 'Torso A',
        exercise: complementary,
      );
      await repo.renameRoutine(savedId, 'Fuerza Actualizada');

      final updated = await repo.getRoutineById(savedId);
      expect(updated!.name, 'Fuerza Actualizada');
      expect(
        updated.days[0].exercises.map((e) => e.exerciseId).toList(),
        <String>[
          'incline_dumbbell_press',
          'barbell_bent_over_row',
          'cable_face_pull',
        ],
      );

      await repo.deleteRoutine(savedId);
      expect(await repo.getRoutineById(savedId), isNull);
      expect(await repo.getRoutines(), isEmpty);
    });
  });

  group('WorkoutSessionRepository persistence and ghost history', () {
    test('saves workouts, respects limit ordering and returns only completed sets for batch ghost lookup', () async {
      final repo = WorkoutSessionRepository(database: db);

      final olderStart = DateTime.utc(2026, 12, 18, 9, 0);
      await repo.saveSession(
        WorkoutSession(
          routineDayName: 'Torso A',
          startedAt: olderStart,
          endedAt: olderStart.add(const Duration(minutes: 45)),
          durationSeconds: 2700,
          totalVolume: 1500,
          estimatedCalories: 240,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 55,
            reps: 10,
            isCompleted: true,
            completedAt: olderStart.add(const Duration(minutes: 6)),
          ),
          WorkoutSet(
            exerciseId: 'barbell_bent_over_row',
            setNumber: 1,
            weightKg: 50,
            reps: 10,
            isCompleted: true,
            completedAt: olderStart.add(const Duration(minutes: 15)),
          ),
        ],
      );

      final newerStart = DateTime.utc(2026, 12, 20, 9, 0);
      await repo.saveSession(
        WorkoutSession(
          routineDayName: 'Torso B',
          startedAt: newerStart,
          endedAt: newerStart.add(const Duration(minutes: 50)),
          durationSeconds: 3000,
          totalVolume: 1920,
          estimatedCalories: 295,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 62.5,
            reps: 8,
            isCompleted: true,
            completedAt: newerStart.add(const Duration(minutes: 5)),
          ),
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 2,
            weightKg: 62.5,
            reps: 8,
            isCompleted: false,
          ),
        ],
      );

      final recentTopOne = await repo.getRecentSessions(limit: 1);
      expect(recentTopOne, hasLength(1));
      expect(recentTopOne.first.routineDayName, 'Torso B');
      expect(recentTopOne.first.totalVolume, 1920);

      final ghostByExercise = await repo.getLastCompletedSetsForExercises(
        <String>[
          'barbell_bench_press',
          'barbell_bent_over_row',
          'barbell_back_squat',
        ],
      );

      expect(ghostByExercise['barbell_bench_press'], hasLength(1));
      expect(ghostByExercise['barbell_bench_press']!.first.weightKg, 62.5);
      expect(ghostByExercise['barbell_bench_press']!.first.reps, 8);

      expect(ghostByExercise['barbell_bent_over_row'], hasLength(1));
      expect(ghostByExercise['barbell_bent_over_row']!.first.weightKg, 50);

      expect(ghostByExercise['barbell_back_squat'], isEmpty);
    });
  });
}
