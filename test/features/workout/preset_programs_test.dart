import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/mesocycle.dart';
import 'package:formlab/features/workout/domain/preset_program_catalog.dart';
import 'package:formlab/features/workout/domain/preset_program_service.dart';
import 'package:formlab/features/workout/domain/progression_engine_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('PresetProgramCatalog integrity', () {
    final seedById = <String, Exercise>{
      for (final ex in initialExerciseSeed) ex.id: ex,
    };

    test('includes at least 4 structured programs covering core splits', () {
      final programs = PresetProgramCatalog.programs;
      expect(programs.length, greaterThanOrEqualTo(4));

      final ids = programs.map((p) => p.id).toSet();
      expect(ids, contains('preset_full_body_3d'));
      expect(ids, contains('preset_upper_lower_4d'));
      expect(ids, contains('preset_ppl_6d'));
      expect(ids, contains('preset_low_impact_3d'));

      expect(
        PresetProgramCatalog.findById('preset_full_body_3d')!.daysPerWeek,
        3,
      );
      expect(
        PresetProgramCatalog.findById('preset_upper_lower_4d')!.daysPerWeek,
        4,
      );
      expect(PresetProgramCatalog.findById('preset_ppl_6d')!.daysPerWeek, 6);
      expect(
        PresetProgramCatalog.findById('preset_low_impact_3d')!.daysPerWeek,
        3,
      );
    });

    test('every exerciseId in every program exists in initialExerciseSeed', () {
      for (final program in PresetProgramCatalog.programs) {
        expect(program.days.length, program.daysPerWeek);
        expect(program.durationWeeks, greaterThanOrEqualTo(4));
        expect(program.includeDeloadWeek, isTrue);
        expect(program.nameEs.trim(), isNotEmpty);
        expect(program.nameEn.trim(), isNotEmpty);
        expect(program.progressionSummaryEs.trim(), isNotEmpty);
        expect(program.progressionSummaryEn.trim(), isNotEmpty);

        for (final day in program.days) {
          expect(day.exercises, isNotEmpty);
          final seenInDay = <String>{};
          for (final item in day.exercises) {
            expect(
              seedById.containsKey(item.exerciseId),
              isTrue,
              reason:
                  'Unknown exerciseId "${item.exerciseId}" in '
                  '${program.id} day ${day.dayIndex}',
            );
            expect(
              seenInDay.add(item.exerciseId),
              isTrue,
              reason:
                  'Duplicate exerciseId "${item.exerciseId}" in '
                  '${program.id} day ${day.dayIndex}',
            );
            expect(item.targetSets, greaterThanOrEqualTo(2));
            expect(item.targetRepMin, greaterThan(0));
            expect(item.targetRepMax, greaterThanOrEqualTo(item.targetRepMin));
            expect(item.targetRir, inInclusiveRange(0, 4));
            expect(item.restSeconds, greaterThanOrEqualTo(30));
          }
        }
      }
    });

    test('low-impact program uses exclusively low-impact, knee-safe exercises', () {
      final lowImpact = PresetProgramCatalog.findById('preset_low_impact_3d')!;
      expect(lowImpact.isLowImpactFocused, isTrue);

      for (final day in lowImpact.days) {
        for (final item in day.exercises) {
          final ex = seedById[item.exerciseId]!;
          expect(
            ex.impactLevel,
            ImpactLevel.low,
            reason: '${ex.id} should be low impact in low-impact program',
          );
          expect(
            ex.hasHighKneeLoad,
            isFalse,
            reason:
                '${ex.id} should not have high knee load in low-impact program',
          );
        }
      }
    });
  });

  group('PresetProgramService adaptation & activation', () {
    const service = PresetProgramService();

    test('adapts higher-impact exercises via ExerciseEquivalenceService when joint protection is active', () {
      final upperLower = PresetProgramCatalog.findById(
        'preset_upper_lower_4d',
      )!;
      final highFatProfile = const UserBodyProfile(
        bodyWeightKg: 108,
        heightCm: 175,
        bodyFatPercent: 34,
      );
      expect(highFatProfile.shouldProtectJoints, isTrue);

      final adaptedPlan = service.buildPlan(
        program: upperLower,
        catalog: initialExerciseSeed,
        bodyProfile: highFatProfile,
        languageCode: 'es',
      );

      expect(adaptedPlan.jointSafeApplied, isTrue);
      expect(adaptedPlan.substitutions, isNotEmpty);

      for (final sub in adaptedPlan.substitutions) {
        expect(sub.replacement.id, isNot(sub.original.id));
        expect(sub.replacement.impactLevel, isNot(ImpactLevel.high));
        expect(sub.replacement.hasHighKneeLoad, isFalse);
        expect(sub.reasonSummary.trim(), isNotEmpty);
      }

      // Ensure no duplicate exercise IDs were created inside any day.
      for (final day in adaptedPlan.routine.days) {
        final ids = day.exercises.map((e) => e.exerciseId).toList();
        expect(ids.toSet().length, ids.length);
      }

      // Standard profile without joint protection keeps original exercises.
      final standardPlan = service.buildPlan(
        program: upperLower,
        catalog: initialExerciseSeed,
        bodyProfile: const UserBodyProfile(
          bodyWeightKg: 76,
          heightCm: 178,
          bodyFatPercent: 14,
        ),
        languageCode: 'en',
      );
      expect(standardPlan.jointSafeApplied, isFalse);
      expect(standardPlan.substitutions, isEmpty);
    });

    test(
      'activates program in SQLite and wires into ProgressionEngineService',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'formlab_preset_program_test_',
        );
        final dbPath = p.join(tempDir.path, 'preset_program_test.db');
        final db = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: dbPath,
        );
        try {
          final routineRepo = RoutineRepository(database: db);
          final mesocycleRepo = MesocycleRepository(database: db);
          final upperLower = PresetProgramCatalog.findById(
            'preset_upper_lower_4d',
          )!;

          final plan = service.buildPlan(
            program: upperLower,
            catalog: initialExerciseSeed,
            languageCode: 'es',
          );

          final result = await service.activateProgram(
            plan: plan,
            routineRepository: routineRepo,
            mesocycleRepository: mesocycleRepo,
          );

          expect(result.routineId, greaterThan(0));
          expect(result.mesocycle.id, isNotNull);
          expect(result.mesocycle.isActive, isTrue);
          expect(result.mesocycle.currentWeek, 1);
          expect(result.mesocycle.totalWeeks, upperLower.durationWeeks);
          expect(result.mesocycle.includeDeloadWeek, isTrue);

          final storedRoutines = await routineRepo.getRoutines();
          expect(storedRoutines, hasLength(1));
          final savedRoutine = storedRoutines.first;
          expect(savedRoutine.name, upperLower.nameEs);
          expect(savedRoutine.days, hasLength(4));
          final firstExercise = savedRoutine.days.first.exercises.first;
          expect(firstExercise.targetRepMin, 6);
          expect(firstExercise.targetRepMax, 8);
          expect(firstExercise.effectiveWeightIncrementKg, 2.5);

          final activeMesocycle = await mesocycleRepo.getActiveMesocycle();
          expect(activeMesocycle, isNotNull);
          expect(activeMesocycle!.name, upperLower.nameEs);

          // Verify ProgressionEngineService consumes both routine rep targets and deload week.
          const engine = ProgressionEngineService();
          final sampleLogs = <WorkoutSet>[
            WorkoutSet(
              sessionId: 1,
              exerciseId: firstExercise.exerciseId,
              setNumber: 1,
              weightKg: 80,
              reps: 8,
              rir: 2,
              isCompleted: true,
            ),
            WorkoutSet(
              sessionId: 1,
              exerciseId: firstExercise.exerciseId,
              setNumber: 2,
              weightKg: 80,
              reps: 8,
              rir: 2,
              isCompleted: true,
            ),
          ];

          final week1Suggestion = engine.evaluate(
            recentSessionsSets: <List<WorkoutSet>>[sampleLogs],
            targetRepMin: firstExercise.effectiveRepMin,
            targetRepMax: firstExercise.effectiveRepMax,
            weightIncrementKg: firstExercise.effectiveWeightIncrementKg,
            targetSets: firstExercise.targetSets,
            isMesocycleDeloadWeek: activeMesocycle.isDeloadWeek,
          );
          expect(week1Suggestion, isNotNull);
          expect(week1Suggestion!.action, ProgressionAction.increaseWeight);
          expect(week1Suggestion.recommendedWeightKg, 82.5);

          final deloadMesocycle = activeMesocycle.copyWith(
            currentWeek: activeMesocycle.totalWeeks,
          );
          expect(deloadMesocycle.isDeloadWeek, isTrue);
          final deloadSuggestion = engine.evaluate(
            recentSessionsSets: <List<WorkoutSet>>[sampleLogs],
            targetRepMin: firstExercise.effectiveRepMin,
            targetRepMax: firstExercise.effectiveRepMax,
            weightIncrementKg: firstExercise.effectiveWeightIncrementKg,
            targetSets: firstExercise.targetSets,
            isMesocycleDeloadWeek: deloadMesocycle.isDeloadWeek,
          );
          expect(deloadSuggestion, isNotNull);
          expect(deloadSuggestion!.action, ProgressionAction.mesocycleDeload);
          expect(deloadSuggestion.isDeloadAdjusted, isTrue);
          expect(deloadSuggestion.recommendedWeightKg, lessThan(80));
        } finally {
          await db.close();
          tempDir.deleteSync(recursive: true);
        }
      },
    );
  });

  group('WorkoutPage preset programs UI flow', () {
    testWidgets(
      'opens PresetProgramsPage, previews & activates a program, and shows active badge',
      (WidgetTester tester) async {
        final exerciseRepo = ExerciseRepository(
          fallbackExercises: initialExerciseSeed,
        );
        final routineRepo = RoutineRepository(inMemoryRoutines: <Routine>[]);
        final sessionRepo = WorkoutSessionRepository(
          inMemorySessions: <WorkoutSession>[],
        );
        final cardioRepo = CardioRepository(
          inMemorySessions: <CardioSession>[],
        );
        final mesocycleRepo = MesocycleRepository(
          inMemoryMesocycles: <Mesocycle>[],
        );
        final profileRepo = UserProfileRepository(
          inMemoryProfile: const UserBodyProfile(
            bodyWeightKg: 105,
            heightCm: 174,
            bodyFatPercent: 33,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WorkoutPage(
                exerciseRepository: exerciseRepo,
                routineRepository: routineRepo,
                sessionRepository: sessionRepo,
                cardioRepository: cardioRepo,
                mesocycleRepository: mesocycleRepo,
                userProfileRepository: profileRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Programas prediseñados'), findsOneWidget);

        await tester.tap(find.text('Programas prediseñados'));
        await tester.pumpAndSettle();

        expect(find.text('Full Body Fundamentos'), findsOneWidget);
        expect(find.text('Upper / Lower Equilibrado'), findsOneWidget);

        await tester.tap(find.text('Upper / Lower Equilibrado'));
        await tester.pumpAndSettle();

        // Low-impact substitution switch should appear pre-enabled for high body fat profile.
        expect(
          find.text('Sustituir ejercicios de alto impacto'),
          findsOneWidget,
        );
        expect(find.text('Activar programa'), findsOneWidget);

        await tester.tap(find.text('Activar programa'));
        await tester.pumpAndSettle();

        // Returned to WorkoutPage with discreet active badge & newly created routine.
        expect(
          find.text('Semana 1 de 6 · Upper / Lower Equilibrado'),
          findsOneWidget,
        );
        await tester.drag(find.byType(ListView), const Offset(0, -450));
        await tester.pumpAndSettle();
        expect(find.text('Upper / Lower Equilibrado'), findsWidgets);
        final savedRoutines = await routineRepo.getRoutines();
        expect(savedRoutines, hasLength(1));
        expect(savedRoutines.first.name, 'Upper / Lower Equilibrado');
      },
    );
  });
}
