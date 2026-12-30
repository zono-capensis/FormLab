import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/profile/body_composition_classifier.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/exercise_adaptation_service.dart';
import 'package:formlab/features/workout/domain/exercise_equivalence_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/presentation/routine_builder_page.dart';
import 'package:formlab/features/workout/presentation/widgets/exercise_detail_sheet.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const equivalenceService = ExerciseEquivalenceService();

  Exercise byId(String id) => initialExerciseSeed.firstWhere((e) => e.id == id);

  group('Exercise Library 2.0 catalog integrity', () {
    test('contains at least 90 unique bilingual exercises covering all environments, equipment and patterns', () {
      expect(initialExerciseSeed.length, greaterThanOrEqualTo(90));

      final ids = initialExerciseSeed.map((e) => e.id).toSet();
      expect(
        ids.length,
        initialExerciseSeed.length,
        reason: 'All built-in exercise IDs must be unique',
      );

      // Preserve key legacy IDs so existing routines & history never break.
      const legacySampleIds = <String>[
        'barbell_bench_press',
        'incline_dumbbell_press',
        'pull_up',
        'barbell_bent_over_row',
        'barbell_overhead_press',
        'barbell_back_squat',
        'leg_press_45',
        'barbell_romanian_deadlift',
        'barbell_hip_thrust',
        'forearm_plank',
        'cable_pallof_press',
        'pool_aqua_walking',
        'pool_easy_swim_recovery',
      ];
      for (final legacyId in legacySampleIds) {
        expect(ids, contains(legacyId));
      }

      // Covers all 4 environments, all 7 equipment types (incl. kettlebell),
      // and all 9 movement patterns (incl. lowImpactCardio).
      for (final env in ExerciseEnvironment.values) {
        expect(
          initialExerciseSeed.any((e) => e.environment == env),
          isTrue,
          reason: 'Missing environment: $env',
        );
      }
      for (final equip in EquipmentType.values) {
        expect(
          initialExerciseSeed.any((e) => e.equipment == equip),
          isTrue,
          reason: 'Missing equipment: $equip',
        );
      }
      for (final pattern in MovementPattern.values) {
        expect(
          initialExerciseSeed.any((e) => e.movementPattern == pattern),
          isTrue,
          reason: 'Missing movement pattern: $pattern',
        );
      }

      // Every built-in exercise includes bilingual names, descriptions,
      // 3-4 execution steps, and 2-3 common mistakes.
      for (final ex in initialExerciseSeed) {
        expect(ex.nameEn, isNotNull, reason: '${ex.id} missing nameEn');
        expect(
          ex.descriptionEn,
          isNotNull,
          reason: '${ex.id} missing descriptionEn',
        );
        expect(
          ex.postureCues.length,
          inInclusiveRange(3, 4),
          reason: '${ex.id} should have 3-4 ES steps',
        );
        expect(
          ex.postureCuesEn.length,
          inInclusiveRange(3, 4),
          reason: '${ex.id} should have 3-4 EN steps',
        );
        expect(
          ex.effectiveCommonMistakes.length,
          inInclusiveRange(2, 3),
          reason: '${ex.id} should have 2-3 ES common mistakes',
        );
        expect(
          ex.commonMistakesEn.length,
          inInclusiveRange(2, 3),
          reason: '${ex.id} should have 2-3 EN common mistakes',
        );
      }
    });
  });

  group('ExerciseEquivalenceService', () {
    test('prioritizes same movement pattern and primary muscle over same-muscle isolation', () {
      final bench = byId('barbell_bench_press');
      final equivalents = equivalenceService.findEquivalents(
        current: bench,
        catalog: initialExerciseSeed,
        reason: SwapReason.equipmentUnavailable,
        languageCode: 'es',
      );

      expect(equivalents, isNotEmpty);
      final top = equivalents.first;
      expect(top.sameMovementPattern, isTrue);
      expect(top.samePrimaryMuscle, isTrue);
      expect(top.exercise.movementPattern, MovementPattern.horizontalPush);
      expect(top.exercise.primaryMuscle, MuscleGroup.chest);
      expect(top.exercise.equipment, isNot(EquipmentType.barbell));
      expect(top.reasonSummary, contains('Mismo patrón'));
    });

    test('respects strict environment and available equipment filters', () {
      final bench = byId('barbell_bench_press');

      // Home + kettlebell filter returns kettlebell_floor_press (same pattern & muscle).
      final homeKb = equivalenceService.findEquivalents(
        current: bench,
        catalog: initialExerciseSeed,
        preferredEnvironment: ExerciseEnvironment.home,
        strictEnvironment: true,
        availableEquipment: const <EquipmentType>{EquipmentType.kettlebell},
        languageCode: 'en',
      );
      expect(homeKb, hasLength(1));
      expect(homeKb.first.exercise.id, 'kettlebell_floor_press');
      expect(homeKb.first.exercise.environment, ExerciseEnvironment.home);
      expect(homeKb.first.reasonSummary, contains('Same pattern'));

      // Park environment filter returns only park horizontal push alternatives.
      final parkPush = equivalenceService.findEquivalents(
        current: bench,
        catalog: initialExerciseSeed,
        preferredEnvironment: ExerciseEnvironment.park,
        strictEnvironment: true,
      );
      expect(parkPush, isNotEmpty);
      expect(
        parkPush.every(
          (e) => e.exercise.environment == ExerciseEnvironment.park,
        ),
        isTrue,
      );
      expect(
        parkPush.first.exercise.movementPattern,
        MovementPattern.horizontalPush,
      );

      // Pool environment filter for horizontal pull returns underwater row.
      final row = byId('barbell_bent_over_row');
      final poolPull = equivalenceService.findEquivalents(
        current: row,
        catalog: initialExerciseSeed,
        preferredEnvironment: ExerciseEnvironment.pool,
        strictEnvironment: true,
      );
      expect(poolPull, isNotEmpty);
      expect(poolPull.first.exercise.id, 'pool_water_push_pull_row');
    });

    test('filters high-impact exercises and surfaces low-impact rationale when body profile requires joint safety', () {
      final squat = byId('barbell_back_squat');
      final jointProtectedProfile = UserBodyProfile(
        bodyWeightKg: 112,
        heightCm: 174,
        bodyFatPercent: 34,
        preferJointSafeExercises: false,
      );
      expect(
        jointProtectedProfile.compositionAssessment.strategy,
        ExerciseRecommendationStrategy.lowImpactJointSafe,
      );

      final equivalentsEs = equivalenceService.findEquivalents(
        current: squat,
        catalog: initialExerciseSeed,
        reason: SwapReason.kneeFriendly,
        bodyProfile: jointProtectedProfile,
        languageCode: 'es',
      );

      expect(equivalentsEs, isNotEmpty);
      expect(
        equivalentsEs.every(
          (e) =>
              e.exercise.impactLevel == ImpactLevel.low &&
              !e.exercise.hasHighKneeLoad,
        ),
        isTrue,
      );
      expect(
        equivalentsEs.first.exercise.movementPattern,
        MovementPattern.kneeDominant,
      );
      expect(
        equivalentsEs.first.reasonSummary,
        contains('Mismo patrón · Bajo impacto articular'),
      );

      final equivalentsEn = equivalenceService.findEquivalents(
        current: squat,
        catalog: initialExerciseSeed,
        reason: SwapReason.kneeFriendly,
        bodyProfile: jointProtectedProfile,
        languageCode: 'en',
      );
      expect(
        equivalentsEn.first.reasonSummary,
        contains('Same pattern · Low joint impact'),
      );
    });
  });

  group('ExerciseDetailSheet & RoutineBuilderPage UI', () {
    testWidgets(
      'ExerciseDetailSheet displays muscles, difficulty, impact, steps and common mistakes in EN',
      (tester) async {
        final exercise = byId('kettlebell_swing');

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: ExerciseDetailSheet(exercise: exercise)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Russian Kettlebell Swing'), findsOneWidget);
        expect(find.text('Intermediate'), findsOneWidget);
        expect(find.text('Low impact'), findsOneWidget);

        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Target muscles'),
          150,
          scrollable: scrollable,
        );
        expect(find.text('Target muscles'), findsOneWidget);
        expect(find.text('Primary:'), findsOneWidget);
        expect(find.text('Secondary:'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Posture cues'),
          150,
          scrollable: scrollable,
        );
        expect(find.textContaining('crisp hip hinge'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Common mistake to avoid'),
          150,
          scrollable: scrollable,
        );
        expect(
          find.textContaining('Lifting the bell with your shoulders'),
          findsOneWidget,
        );
        expect(find.textContaining('Squatting up and down'), findsOneWidget);
      },
    );

    testWidgets(
      'RoutineBuilderPage swaps an exercise using ExerciseEquivalenceService',
      (tester) async {
        final bench = byId('barbell_bench_press');
        final initialRoutine = Routine(
          id: 1,
          name: 'Empuje Base',
          description: 'Rutina de prueba',
          goal: RoutineGoal.hypertrophy,
          daysPerWeek: 1,
          estimatedMinutes: 45,
          isGenerated: false,
          createdAt: DateTime.utc(2026, 12, 30),
          days: <RoutineDay>[
            RoutineDay(
              dayIndex: 1,
              dayName: 'Día 1',
              exercises: <RoutineExercise>[
                RoutineExercise(
                  routineId: 1,
                  dayIndex: 1,
                  dayName: 'Día 1',
                  exerciseId: bench.id,
                  orderIndex: 0,
                  targetSets: 3,
                  targetReps: '8-12',
                  restSeconds: 90,
                  exercise: bench,
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoutineBuilderPage(
              initialRoutine: initialRoutine,
              routineRepository: RoutineRepository(
                inMemoryRoutines: <Routine>[initialRoutine],
              ),
              exerciseRepository: ExerciseRepository(
                fallbackExercises: initialExerciseSeed,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byTooltip('Cambiar'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byTooltip('Cambiar'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Mismo patrón'), findsWidgets);
        await tester.tap(find.text('Usar reemplazo').first);
        await tester.pumpAndSettle();

        expect(find.text('Press de banca plano con barra'), findsNothing);
      },
    );
  });
}
