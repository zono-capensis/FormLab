import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/progress/domain/progress_analytics.dart';
import 'package:formlab/features/progress/domain/progress_analytics_service.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/exercise_adaptation_service.dart';
import 'package:formlab/features/workout/domain/plate_calculator_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/active_workout_screen.dart';
import 'package:formlab/features/workout/presentation/exercise_catalog_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('PlateCalculatorService', () {
    const calculator = PlateCalculatorService();

    test('computes minimal standard plates per side for 20kg, 15kg and custom bars', () {
      final res100 = calculator.calculate(targetWeightKg: 100, barWeightKg: 20);
      expect(res100.isExact, isTrue);
      expect(res100.achievableWeightKg, 100);
      expect(res100.expandedPlatesPerSide, <double>[25, 15]);

      final res62_5 = calculator.calculate(
        targetWeightKg: 62.5,
        barWeightKg: 20,
      );
      expect(res62_5.isExact, isTrue);
      expect(res62_5.expandedPlatesPerSide, <double>[20, 1.25]);

      final res15Bar = calculator.calculate(
        targetWeightKg: 45,
        barWeightKg: 15,
      );
      expect(res15Bar.isExact, isTrue);
      expect(res15Bar.expandedPlatesPerSide, <double>[15]);

      final customBar = calculator.calculate(
        targetWeightKg: 37,
        barWeightKg: 12,
      );
      expect(customBar.isExact, isTrue);
      expect(customBar.expandedPlatesPerSide, <double>[10, 2.5]);
    });

    test('handles below-bar weight and non-exact increments safely', () {
      final below = calculator.calculate(targetWeightKg: 15, barWeightKg: 20);
      expect(below.isBelowBarWeight, isTrue);
      expect(below.platesPerSide, isEmpty);

      final odd = calculator.calculate(targetWeightKg: 61, barWeightKg: 20);
      expect(odd.isExact, isFalse);
      expect(odd.achievableWeightKg, 60);
      expect(odd.remainderKg, 1.0);
    });
  });

  group('Advanced set types & warmup analytics exclusion', () {
    test('excludes warmup sets from effective volume, muscle breakdown, 1RM and PRs', () {
      const analytics = ProgressAnalyticsService();
      final bench = initialExerciseSeed.firstWhere(
        (e) => e.id == 'barbell_bench_press',
      );
      final day = DateTime(2026, 12, 20, 10, 0);

      final session = WorkoutSession(
        routineDayName: 'Torso A',
        startedAt: day,
        endedAt: day.add(const Duration(minutes: 45)),
        durationSeconds: 2700,
        // Even if raw totalVolume included warmup, effectiveVolume ignores it.
        totalVolume: 9999,
        estimatedCalories: 300,
        sets: <WorkoutSet>[
          WorkoutSet(
            exerciseId: bench.id,
            setNumber: 1,
            weightKg: 120, // Deliberately huge warmup to prove exclusion.
            reps: 10,
            isCompleted: true,
            setType: WorkoutSetType.warmup,
          ),
          WorkoutSet(
            exerciseId: bench.id,
            setNumber: 2,
            weightKg: 80,
            reps: 5,
            isCompleted: true,
            setType: WorkoutSetType.normal,
            supersetGroupId: 'A',
          ),
          WorkoutSet(
            exerciseId: bench.id,
            setNumber: 3,
            weightKg: 60,
            reps: 10,
            isCompleted: true,
            setType: WorkoutSetType.dropset,
            supersetGroupId: 'A',
          ),
        ],
      );

      // Effective volume = 80*5 (400) + 60*10 (600) = 1000 (warmup 120*10 excluded).
      expect(session.effectiveVolume, 1000);
      expect(session.workingSetsCount, 2);

      final snapshot = analytics.buildSnapshot(
        range: ProgressTimeRange.days30,
        workoutSessions: <WorkoutSession>[session],
        cardioSessions: const <CardioSession>[],
        checkins: const [],
        mobilityLogs: const <MobilityLog>[],
        catalog: initialExerciseSeed,
        now: day,
      );
      expect(snapshot.summary.totalVolumeKg, 1000);
      expect(snapshot.muscleBreakdown.first.setsCount, 2);
      expect(snapshot.muscleBreakdown.first.volumeKg, 1000);

      final report = analytics.buildExerciseProgression(
        exercise: bench,
        workoutSessions: <WorkoutSession>[session],
        range: ProgressTimeRange.days30,
        now: day,
      );
      expect(report.points, hasLength(1));
      expect(report.points.first.sessionVolumeKg, 1000);
      expect(report.personalRecord!.maxWeightKg, 80);
      expect(
        report.personalRecord!.bestEstimated1RmKg,
        closeTo(
          ProgressAnalyticsService.estimateOneRepMax(weightKg: 80, reps: 5),
          0.01,
        ),
      );
    });

    test('persists setType and supersetGroupId in SQLite v6', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final start = DateTime.utc(2026, 12, 22, 9, 0);
      await db.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Push',
          startedAt: start,
          endedAt: start.add(const Duration(minutes: 40)),
          durationSeconds: 2400,
          totalVolume: 800,
          estimatedCalories: 260,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 40,
            reps: 10,
            isCompleted: true,
            setType: WorkoutSetType.warmup,
          ),
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 2,
            weightKg: 80,
            reps: 10,
            isCompleted: true,
            setType: WorkoutSetType.myorep,
            supersetGroupId: 'B',
          ),
        ],
      );

      final loaded = await db.getRecentWorkoutSessions();
      expect(loaded, hasLength(1));
      expect(loaded.first.sets, hasLength(2));
      expect(loaded.first.sets[0].setType, WorkoutSetType.warmup);
      expect(loaded.first.sets[1].setType, WorkoutSetType.myorep);
      expect(loaded.first.sets[1].supersetGroupId, 'B');
    });
  });

  group('Body profile, joint-safe filtering and aquatic pool catalog', () {
    test(
      'UserBodyProfile computes BMI and triggers joint protection at BMI >= 30',
      () async {
        final db = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        );
        addTearDown(db.close);

        final repo = UserProfileRepository(database: db);
        const highBmiProfile = UserBodyProfile(
          bodyWeightKg: 98,
          heightCm: 175,
          preferJointSafeExercises: false,
        );

        expect(highBmiProfile.bmi, closeTo(32.0, 0.1));
        expect(highBmiProfile.isHighBmi, isTrue);
        expect(highBmiProfile.shouldProtectJoints, isTrue);

        await repo.saveProfile(highBmiProfile);
        final reloaded = await repo.getProfile();
        expect(reloaded.bodyWeightKg, 98.0);
        expect(reloaded.heightCm, 175.0);
        expect(reloaded.isHighBmi, isTrue);
        expect(reloaded.shouldProtectJoints, isTrue);
      },
    );

    test('includes bilingual aquatic pool exercises and generates pool / joint-safe routines', () {
      final poolExercises = initialExerciseSeed
          .where((e) => e.environment == ExerciseEnvironment.pool)
          .toList(growable: false);

      expect(poolExercises.length, greaterThanOrEqualTo(6));
      expect(
        poolExercises.every((e) => e.impactLevel == ImpactLevel.low),
        isTrue,
      );
      expect(
        poolExercises.every(
          (e) =>
              e.localizedName('es').isNotEmpty &&
              e.localizedName('en') != e.localizedName('es'),
        ),
        isTrue,
      );

      const generator = RoutineGeneratorService();

      // Pool routine uses aquatic low-impact exercises.
      final poolRoutine = generator.generate(
        catalog: initialExerciseSeed,
        config: const RoutineGeneratorConfig(
          daysPerWeek: 3,
          estimatedMinutes: 45,
          goal: RoutineGoal.recomposition,
          equipmentOptions: <GeneratorEquipmentOption>{
            GeneratorEquipmentOption.bodyweight,
          },
          environment: ExerciseEnvironment.pool,
        ),
      );
      final allPoolPicked = poolRoutine.days
          .expand((d) => d.exercises)
          .map((re) => re.exercise!)
          .toList(growable: false);
      expect(allPoolPicked, isNotEmpty);
      expect(
        allPoolPicked.every((e) => e.environment == ExerciseEnvironment.pool),
        isTrue,
      );

      // Joint-safe gym routine avoids high knee-load barbell back squat.
      final jointSafeRoutine = generator.generate(
        catalog: initialExerciseSeed,
        config: const RoutineGeneratorConfig(
          daysPerWeek: 4,
          estimatedMinutes: 60,
          goal: RoutineGoal.hypertrophy,
          equipmentOptions: <GeneratorEquipmentOption>{
            GeneratorEquipmentOption.fullGym,
          },
          environment: ExerciseEnvironment.gym,
          jointSafeMode: true,
        ),
      );
      final pickedIds = jointSafeRoutine.days
          .expand((d) => d.exercises)
          .map((re) => re.exerciseId)
          .toSet();
      expect(pickedIds.contains('barbell_back_squat'), isFalse);

      // Live swap in joint-safe mode warns on barbell_back_squat and prioritizes low-impact.
      const adaptation = ExerciseAdaptationService();
      final squat = initialExerciseSeed.firstWhere(
        (e) => e.id == 'barbell_back_squat',
      );
      expect(
        adaptation.shouldWarnJointImpact(squat, jointSafeMode: true),
        isTrue,
      );
      final swaps = adaptation.findSwapAlternatives(
        current: squat,
        catalog: initialExerciseSeed,
        reason: SwapReason.kneeFriendly,
        jointSafeMode: true,
      );
      expect(swaps, isNotEmpty);
      expect(swaps.first.exercise.impactLevel, ImpactLevel.low);
    });
  });

  group('ActiveWorkoutScreen v1.4 UI & Pool Catalog filter', () {
    testWidgets(
      'opens plate calculator, taps inline ghost pill and marks warmup set',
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
              targetReps: '8-10',
              restSeconds: 90,
              exercise: bench,
            ),
          ],
        );
        final priorSession = WorkoutSession(
          id: 1,
          routineDayName: 'Torso A',
          startedAt: DateTime(2026, 12, 18, 9, 0),
          endedAt: DateTime(2026, 12, 18, 9, 45),
          durationSeconds: 2700,
          totalVolume: 600,
          estimatedCalories: 220,
          sets: <WorkoutSet>[
            WorkoutSet(
              sessionId: 1,
              exerciseId: bench.id,
              setNumber: 1,
              weightKg: 60,
              reps: 10,
              isCompleted: true,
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
                inMemoryProfile: const UserBodyProfile(
                  bodyWeightKg: 80,
                  heightCm: 175,
                ),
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

        // Inline previous-session value is shown and tappable.
        expect(find.text('Últ: 60 kg × 10'), findsWidgets);
        await tester.tap(find.text('Últ: 60 kg × 10').first);
        await tester.pumpAndSettle();

        // Open Plate Calculator on barbell exercise and apply 60 kg.
        await tester.tap(find.byTooltip('Calculadora de discos'));
        await tester.pumpAndSettle();
        expect(find.text('Calculadora de discos'), findsOneWidget);
        expect(find.text('1 × 20 kg'), findsOneWidget);

        await tester.tap(find.text('Aplicar 60 kg a la serie'));
        await tester.pumpAndSettle();

        // Mark set 1 as Warm-up (W) and complete it -> live volume remains 0 kg.
        await tester.tap(find.text('1').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Calentamiento'));
        await tester.pumpAndSettle();
        expect(find.text('W'), findsOneWidget);

        await tester.tap(find.byTooltip('Completar serie').first);
        await tester.pumpAndSettle();
        expect(find.text('1 series · 0 kg'), findsOneWidget);
      },
    );

    testWidgets('ExerciseCatalogPage filters aquatic Pool exercises', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExerciseCatalogPage(
            repository: ExerciseRepository(
              fallbackExercises: initialExerciseSeed,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'Pool'));
      await tester.pumpAndSettle();

      expect(find.text('Brisk Pool Walking (Aqua Walking)'), findsOneWidget);
      expect(find.text('Deep-Water Aqua Jogging'), findsOneWidget);
      expect(find.text('Press de banca plano con barra'), findsNothing);
    });
  });
}
