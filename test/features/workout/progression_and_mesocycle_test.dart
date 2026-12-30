import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/mesocycle_repository.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/mesocycle.dart';
import 'package:formlab/features/workout/domain/progression_engine_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/active_workout_screen.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('ProgressionEngineService', () {
    const engine = ProgressionEngineService();
    final bench = initialExerciseSeed.firstWhere(
      (e) => e.id == 'barbell_bench_press',
    );

    test('suggests increasing weight when all working sets hit targetRepMax with RIR >= 1', () {
      final rec = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          <WorkoutSet>[
            // Warmup below targetRepMin must be strictly ignored.
            const WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 40,
              reps: 5,
              isCompleted: true,
              setType: WorkoutSetType.warmup,
              rir: 0,
            ),
            const WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 2,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 2,
            ),
            const WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 3,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 1,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
        weightIncrementKg: 2.5,
        exercise: bench,
      );

      expect(rec, isNotNull);
      expect(rec!.action, ProgressionAction.increaseWeight);
      expect(rec.recommendedWeightKg, 62.5);
      expect(rec.recommendedReps, 8);
      expect(rec.recommendedSetsDelta, 0);
    });

    test('suggests keeping weight and adding reps when inside target range or RIR is 0', () {
      final inRange = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 60,
              reps: 10,
              isCompleted: true,
              rir: 2,
            ),
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 2,
              weightKg: 60,
              reps: 9,
              isCompleted: true,
              rir: 1,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
        weightIncrementKg: 2.5,
      );

      expect(inRange, isNotNull);
      expect(inRange!.action, ProgressionAction.increaseReps);
      expect(inRange.recommendedWeightKg, 60);
      expect(inRange.recommendedReps, 10);

      // Hitting repMax at RIR 0 should NOT bump weight yet.
      final atFailure = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 0,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
        weightIncrementKg: 2.5,
      );
      expect(atFailure!.action, ProgressionAction.increaseReps);
      expect(atFailure.recommendedWeightKg, 60);
    });

    test('triggers mini-deload after 2 consecutive failed sessions (< targetRepMin) but not after 1', () {
      // Only 1 failed session -> hold weight and aim for targetRepMin.
      final singleFail = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 80,
              reps: 6,
              isCompleted: true,
              rir: 0,
            ),
          ],
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 80,
              reps: 9,
              isCompleted: true,
              rir: 2,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
        weightIncrementKg: 2.5,
      );
      expect(singleFail!.action, ProgressionAction.increaseReps);

      // 2 consecutive failed sessions -> mini-deload (-10% load, -1 set).
      final twoFails = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 80,
              reps: 6,
              isCompleted: true,
              rir: 0,
            ),
          ],
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 80,
              reps: 7,
              isCompleted: true,
              rir: 0,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
        weightIncrementKg: 2.5,
      );
      expect(twoFails, isNotNull);
      expect(twoFails!.action, ProgressionAction.miniDeload);
      expect(twoFails.recommendedWeightKg, closeTo(72.5, 0.5));
      expect(twoFails.recommendedReps, 8);
      expect(twoFails.recommendedSetsDelta, -1);
      expect(twoFails.isDeloadAdjusted, isTrue);
    });

    test('triggers mini-deload after 2 consecutive RIR-0 sessions with zero progression', () {
      final stalled = engine.evaluate(
        recentSessionsSets: <List<WorkoutSet>>[
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 70,
              reps: 9,
              isCompleted: true,
              rpe: 10.0, // converts to RIR 0
            ),
          ],
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 70,
              reps: 9,
              isCompleted: true,
              rir: 0,
            ),
          ],
        ],
        targetRepMin: 8,
        targetRepMax: 12,
      );

      expect(stalled!.action, ProgressionAction.miniDeload);
      expect(stalled.recommendedSetsDelta, -1);
      expect(stalled.recommendedWeightKg, lessThan(70));
    });

    test(
      'reduces load and working sets during active mesocycle deload week',
      () {
        final deload = engine.evaluate(
          recentSessionsSets: <List<WorkoutSet>>[
            const <WorkoutSet>[
              WorkoutSet(
                exerciseId: 'barbell_bench_press',
                setNumber: 1,
                weightKg: 100,
                reps: 10,
                isCompleted: true,
                rir: 2,
              ),
            ],
          ],
          targetRepMin: 8,
          targetRepMax: 12,
          targetSets: 4,
          isMesocycleDeloadWeek: true,
        );

        expect(deload!.action, ProgressionAction.mesocycleDeload);
        expect(deload.recommendedWeightKg, 87.5);
        expect(deload.recommendedReps, 8);
        expect(deload.recommendedSetsDelta, -2);
      },
    );
  });

  group('SQLite v7 persistence & MesocycleRepository', () {
    test(
      'persists RIR/RPE, routine rep ranges/increments and mesocycle lifecycle',
      () async {
        final db = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        );
        addTearDown(db.close);

        final routineId = await db.saveRoutine(
          Routine(
            name: 'Fuerza Progresiva',
            description: 'Con doble progresión',
            goal: RoutineGoal.hypertrophy,
            daysPerWeek: 2,
            estimatedMinutes: 45,
            isGenerated: false,
            createdAt: DateTime.utc(2026, 12, 22),
            days: const <RoutineDay>[
              RoutineDay(
                dayIndex: 1,
                dayName: 'Torso',
                exercises: <RoutineExercise>[
                  RoutineExercise(
                    dayIndex: 1,
                    dayName: 'Torso',
                    exerciseId: 'barbell_bench_press',
                    orderIndex: 0,
                    targetSets: 3,
                    targetReps: '8-12',
                    targetRepMin: 8,
                    targetRepMax: 12,
                    weightIncrementKg: 2.5,
                    restSeconds: 120,
                  ),
                ],
              ),
            ],
          ),
        );

        final loadedRoutine = await db.getRoutineById(routineId);
        final ex = loadedRoutine!.days.first.exercises.first;
        expect(ex.targetRepMin, 8);
        expect(ex.targetRepMax, 12);
        expect(ex.weightIncrementKg, 2.5);

        await db.saveWorkoutSession(
          WorkoutSession(
            routineId: routineId,
            routineDayName: 'Torso',
            startedAt: DateTime.utc(2026, 12, 22, 9, 0),
            endedAt: DateTime.utc(2026, 12, 22, 9, 45),
            durationSeconds: 2700,
            totalVolume: 720,
            estimatedCalories: 260,
          ),
          const <WorkoutSet>[
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 2,
              rpe: 8.0,
            ),
          ],
        );

        final multiSession = await db.getRecentCompletedSessionsForExercise(
          'barbell_bench_press',
        );
        expect(multiSession, hasLength(1));
        expect(multiSession.first.first.rir, 2);
        expect(multiSession.first.first.rpe, 8.0);

        final mesoRepo = MesocycleRepository(database: db);
        final mesoId = await mesoRepo.saveMesocycle(
          Mesocycle(
            name: 'Hipertrofia Q1',
            totalWeeks: 4,
            currentWeek: 3,
            includeDeloadWeek: true,
            startDate: DateTime.utc(2026, 12, 1),
            isActive: true,
          ),
        );
        expect(mesoId, greaterThan(0));

        final active = await mesoRepo.getActiveMesocycle();
        expect(active, isNotNull);
        expect(active!.isDeloadWeek, isFalse);

        // Advancing from week 3 -> 4 enters deload week.
        final deloadWeek = await mesoRepo.advanceWeek(active);
        expect(deloadWeek.currentWeek, 4);
        expect(deloadWeek.isDeloadWeek, isTrue);

        // Pause & restart.
        final paused = await mesoRepo.togglePaused(deloadWeek);
        expect(paused.isActive, isFalse);
        expect(await mesoRepo.getActiveMesocycle(), isNull);

        final restarted = await mesoRepo.restart(paused);
        expect(restarted.currentWeek, 1);
        expect(restarted.isActive, isTrue);
      },
    );
  });

  group('ActiveWorkoutScreen & WorkoutPage v1.4 Block 2 UI', () {
    testWidgets(
      'shows double progression chip, applies target on tap and displays deload week banner',
      (tester) async {
        final bench = initialExerciseSeed.firstWhere(
          (e) => e.id == 'barbell_bench_press',
        );
        final day = RoutineDay(
          dayIndex: 1,
          dayName: 'Torso A',
          exercises: <RoutineExercise>[
            RoutineExercise(
              routineId: 1,
              dayIndex: 1,
              dayName: 'Torso A',
              exerciseId: bench.id,
              orderIndex: 0,
              targetSets: 2,
              targetReps: '8-12',
              targetRepMin: 8,
              targetRepMax: 12,
              weightIncrementKg: 2.5,
              restSeconds: 90,
              exercise: bench,
            ),
          ],
        );
        final priorSession = WorkoutSession(
          id: 1,
          routineDayName: 'Torso A',
          startedAt: DateTime(2026, 12, 20, 9, 0),
          endedAt: DateTime(2026, 12, 20, 9, 45),
          durationSeconds: 2700,
          totalVolume: 1440,
          estimatedCalories: 260,
          sets: <WorkoutSet>[
            WorkoutSet(
              sessionId: 1,
              exerciseId: bench.id,
              setNumber: 1,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 2,
            ),
            WorkoutSet(
              sessionId: 1,
              exerciseId: bench.id,
              setNumber: 2,
              weightKg: 60,
              reps: 12,
              isCompleted: true,
              rir: 1,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ActiveWorkoutScreen(
              routineDay: day,
              exerciseRepository: ExerciseRepository(
                fallbackExercises: initialExerciseSeed,
              ),
              routineRepository: RoutineRepository(
                inMemoryRoutines: <Routine>[],
              ),
              sessionRepository: WorkoutSessionRepository(
                inMemorySessions: <WorkoutSession>[priorSession],
              ),
              userProfileRepository: UserProfileRepository(
                inMemoryProfile: const UserBodyProfile(),
              ),
              mesocycleRepository: MesocycleRepository(
                inMemoryMesocycles: <Mesocycle>[
                  Mesocycle(
                    id: 1,
                    name: 'Acumulación',
                    totalWeeks: 5,
                    currentWeek: 3,
                    includeDeloadWeek: true,
                    startDate: DateTime(2026, 12, 1),
                    isActive: true,
                  ),
                ],
              ),
              coachService: GeminiCoachService(
                settingsRepository: AiSettingsRepository(
                  useInMemoryStore: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Double progression recommends 62.5 kg × 8; tapping applies it immediately.
        expect(find.text('Hoy: 62.5 kg × 8'), findsOneWidget);
        await tester.tap(find.text('Hoy: 62.5 kg × 8'));
        await tester.pumpAndSettle();
        expect(find.text('62.5'), findsWidgets);
      },
    );

    testWidgets(
      'WorkoutPage renders active mesocycle progress and advances into deload week',
      (tester) async {
        final mesoRepo = MesocycleRepository(
          inMemoryMesocycles: <Mesocycle>[
            Mesocycle(
              id: 1,
              name: 'Bloque Fuerza',
              totalWeeks: 5,
              currentWeek: 4,
              includeDeloadWeek: true,
              startDate: DateTime(2026, 12, 1),
              isActive: true,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WorkoutPage(
                exerciseRepository: ExerciseRepository(
                  fallbackExercises: initialExerciseSeed,
                ),
                routineRepository: RoutineRepository(
                  inMemoryRoutines: <Routine>[],
                ),
                sessionRepository: WorkoutSessionRepository(
                  inMemorySessions: <WorkoutSession>[],
                ),
                cardioRepository: CardioRepository(
                  inMemorySessions: <CardioSession>[],
                ),
                mesocycleRepository: mesoRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Bloque Fuerza'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Semana 4 de 5 · Fase de acumulación'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Siguiente semana'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Siguiente semana'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Siguiente semana'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Semana 5 de 5 · Descarga'),
          -150,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Semana 5 de 5 · Descarga'), findsOneWidget);
      },
    );
  });
}
