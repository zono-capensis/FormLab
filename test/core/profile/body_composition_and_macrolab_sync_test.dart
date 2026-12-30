import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/ecosystem/macrolab_profile_sync_service.dart';
import 'package:formlab/core/profile/body_composition_classifier.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/features/settings/presentation/settings_page.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/mesocycle_repository.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/exercise_adaptation_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('BodyCompositionClassifier', () {
    const classifier = BodyCompositionClassifier();

    test('does NOT falsely force low-impact on muscular lifter with BMI >= 30 and low body fat', () {
      const muscularHighBmi = UserBodyProfile(
        bodyWeightKg: 100.0,
        heightCm: 175.0, // BMI 32.65
        bodyFatPercent: 14.0,
        muscleLevel: MuscleLevel.advanced,
        trainingGoal: TrainingGoal.muscleGain,
      );

      final assessment = classifier.classify(muscularHighBmi);
      expect(muscularHighBmi.isHighBmi, isTrue);
      expect(assessment.tier, BodyCompositionTier.leanMuscular);
      expect(assessment.recommendLowImpact, isFalse);
      expect(muscularHighBmi.shouldProtectJoints, isFalse);
      expect(assessment.allowHeavyCompounds, isTrue);
      expect(assessment.isHighBmiMuscularOverride, isTrue);
      expect(
        assessment.strategy,
        ExerciseRecommendationStrategy.hypertrophyHeavyCompounds,
      );
    });

    test('respects self-assessed lean/athletic composition when exact body fat % is unknown', () {
      const athleticSelfAssessed = UserBodyProfile(
        bodyWeightKg: 96.0,
        heightCm: 176.0, // BMI 31.0
        selfAssessedBodyComp: SelfAssessedBodyComp.leanAthletic,
        trainingGoal: TrainingGoal.muscleGain,
      );

      final assessment = classifier.classify(athleticSelfAssessed);
      expect(assessment.tier, BodyCompositionTier.leanMuscular);
      expect(assessment.recommendLowImpact, isFalse);
      expect(assessment.isHighBmiMuscularOverride, isTrue);
    });

    test('enables low-impact joint protection for high body fat / overweight beginner', () {
      const highFatBeginner = UserBodyProfile(
        bodyWeightKg: 104.0,
        heightCm: 172.0,
        bodyFatPercent: 32.0,
        muscleLevel: MuscleLevel.beginner,
        trainingGoal: TrainingGoal.fatLoss,
      );

      final assessment = classifier.classify(highFatBeginner);
      expect(assessment.tier, BodyCompositionTier.highFatOverweight);
      expect(assessment.recommendLowImpact, isTrue);
      expect(highFatBeginner.shouldProtectJoints, isTrue);
      expect(assessment.allowHeavyCompounds, isFalse);
      expect(
        assessment.strategy,
        ExerciseRecommendationStrategy.lowImpactJointSafe,
      );
      expect(assessment.recommendedCardioTypes, contains('elliptical'));
      expect(assessment.recommendedCardioTypes, contains('pool'));
    });

    test('assigns recompositionControlled with 60-90s rest for moderate fat recomposition profile', () {
      const recompProfile = UserBodyProfile(
        bodyWeightKg: 82.0,
        heightCm: 176.0,
        bodyFatPercent: 22.0,
        muscleLevel: MuscleLevel.intermediate,
        trainingGoal: TrainingGoal.recomposition,
      );

      final assessment = classifier.classify(recompProfile);
      expect(assessment.tier, BodyCompositionTier.recompositionBalanced);
      expect(assessment.recommendLowImpact, isFalse);
      expect(
        assessment.strategy,
        ExerciseRecommendationStrategy.recompositionControlled,
      );
      expect(assessment.suggestedRestSecondsMin, 60);
      expect(assessment.suggestedRestSecondsMax, 90);
    });
  });

  group('MacroLabProfileSyncService', () {
    final syncService = MacroLabProfileSyncService();

    test('parses full v1.6 MacroLab JSON with all optional fields', () {
      final rawJson = jsonEncode(<String, Object?>{
        'source': 'macrolab',
        'schemaVersion': 1,
        'bodyWeightKg': 84.5,
        'heightCm': 178,
        'bodyFatPercent': 21.5,
        'goal': 'recomposition',
        'muscleLevel': 'intermediate',
        'updatedAt': '2026-12-23T08:00:00.000Z',
      });

      final parsed = syncService.parseInput(rawJson);
      expect(parsed, isNotNull);
      expect(parsed!.bodyWeightKg, 84.5);
      expect(parsed.heightCm, 178.0);
      expect(parsed.bodyFatPercent, 21.5);
      expect(parsed.goal, TrainingGoal.recomposition);
      expect(parsed.muscleLevel, MuscleLevel.intermediate);
      expect(parsed.updatedAt, DateTime.utc(2026, 12, 23, 8, 0));
    });

    test('remains 100% backward-compatible with legacy MacroLab JSON missing new fields', () {
      final legacyJson = jsonEncode(<String, Object?>{
        'source': 'macrolab',
        'schemaVersion': 1,
        'weight': 79.0,
        'height': 175,
      });

      final parsed = syncService.parseJson(legacyJson);
      expect(parsed, isNotNull);
      expect(parsed!.bodyWeightKg, 79.0);
      expect(parsed.heightCm, 175.0);
      expect(parsed.bodyFatPercent, isNull);
      expect(parsed.goal, isNull);
      expect(parsed.muscleLevel, isNull);
      expect(parsed.updatedAt, isNull);
    });

    test(
      'parses formlab://profile deep link and detects newer local profile',
      () {
        final uri = Uri.parse(
          'formlab://profile?weight=95.0&height=175&bf=31.0&goal=fat_loss'
          '&muscle_level=beginner&updated_at=2026-12-20T10:00:00.000Z',
        );
        final parsed = syncService.parseDeepLink(uri);
        expect(parsed, isNotNull);
        expect(parsed!.bodyWeightKg, 95.0);
        expect(parsed.heightCm, 175.0);
        expect(parsed.bodyFatPercent, 31.0);
        expect(parsed.goal, TrainingGoal.fatLoss);
        expect(parsed.muscleLevel, MuscleLevel.beginner);

        final roundTrip = syncService.parseDeepLink(parsed.toDeepLinkUri());
        expect(roundTrip?.bodyWeightKg, 95.0);
        expect(roundTrip?.goal, TrainingGoal.fatLoss);

        final currentLocal = UserBodyProfile(
          bodyWeightKg: 93.0,
          heightCm: 175.0,
          profileUpdatedAt: DateTime.utc(2026, 12, 22, 12, 0),
        );
        final preview = syncService.evaluateImport(
          currentProfile: currentLocal,
          payload: parsed,
          now: DateTime.utc(2026, 12, 23, 9, 0),
        );
        expect(preview.localIsNewer, isTrue);
        expect(preview.mergedProfile.bodyWeightKg, 95.0);
        expect(
          preview.mergedProfile.macrolabSyncedAt,
          DateTime.utc(2026, 12, 23, 9, 0),
        );
      },
    );
  });

  group('Body-composition exercise selection & SQLite persistence', () {
    test(
      'RoutineGeneratorService adapts rest and exercise selection per strategy',
      () {
        const generator = RoutineGeneratorService();

        final lowImpactRoutine = generator.generate(
          catalog: initialExerciseSeed,
          config: const RoutineGeneratorConfig(
            daysPerWeek: 3,
            estimatedMinutes: 45,
            goal: RoutineGoal.recomposition,
            equipmentOptions: <GeneratorEquipmentOption>{
              GeneratorEquipmentOption.fullGym,
            },
            recommendationStrategy:
                ExerciseRecommendationStrategy.lowImpactJointSafe,
          ),
        );
        final lowImpactExercises = lowImpactRoutine.days
            .expand((d) => d.exercises)
            .map((e) => e.exercise!)
            .toList();
        expect(
          lowImpactExercises.every((e) => e.impactLevel != ImpactLevel.high),
          isTrue,
        );

        final recompRoutine = generator.generate(
          catalog: initialExerciseSeed,
          config: const RoutineGeneratorConfig(
            daysPerWeek: 3,
            estimatedMinutes: 45,
            goal: RoutineGoal.recomposition,
            equipmentOptions: <GeneratorEquipmentOption>{
              GeneratorEquipmentOption.fullGym,
            },
            recommendationStrategy:
                ExerciseRecommendationStrategy.recompositionControlled,
          ),
        );
        for (final day in recompRoutine.days) {
          for (final item in day.exercises) {
            expect(item.restSeconds, inInclusiveRange(60, 90));
          }
        }

        const adaptation = ExerciseAdaptationService();
        final squat = initialExerciseSeed.firstWhere(
          (e) => e.id == 'barbell_back_squat',
        );
        expect(
          adaptation.shouldWarnJointImpact(
            squat,
            jointSafeMode: false,
            recommendationStrategy:
                ExerciseRecommendationStrategy.lowImpactJointSafe,
          ),
          isTrue,
        );
        expect(
          adaptation.shouldWarnJointImpact(
            squat,
            jointSafeMode: false,
            recommendationStrategy:
                ExerciseRecommendationStrategy.hypertrophyHeavyCompounds,
          ),
          isFalse,
        );
      },
    );

    test('UserProfileRepository persists body composition and MacroLab sync timestamp', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final repo = UserProfileRepository(database: db);
      final syncedAt = DateTime.utc(2026, 12, 23, 9, 30);

      await repo.saveProfile(
        UserBodyProfile(
          bodyWeightKg: 86.0,
          heightCm: 178.0,
          bodyFatPercent: 20.5,
          trainingGoal: TrainingGoal.recomposition,
          muscleLevel: MuscleLevel.intermediate,
          macrolabSyncedAt: syncedAt,
          profileUpdatedAt: syncedAt,
        ),
      );

      final reloaded = await repo.getProfile();
      expect(reloaded.bodyWeightKg, 86.0);
      expect(reloaded.heightCm, 178.0);
      expect(reloaded.bodyFatPercent, 20.5);
      expect(reloaded.trainingGoal, TrainingGoal.recomposition);
      expect(reloaded.muscleLevel, MuscleLevel.intermediate);
      expect(reloaded.macrolabSyncedAt, syncedAt);
      expect(reloaded.isSyncedFromMacroLab, isTrue);
    });
  });

  group('Settings & Workout UI integration', () {
    testWidgets(
      'SettingsPage imports MacroLab JSON and WorkoutPage shows adaptation banner',
      (tester) async {
        final profileRepo = UserProfileRepository(
          inMemoryProfile: const UserBodyProfile(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(
              themeController: ThemeController(useInMemoryStore: true),
              initialSection: SettingsSection.profile,
              aiSettingsRepository: AiSettingsRepository(
                useInMemoryStore: true,
              ),
              userProfileRepository: profileRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Importar perfil desde MacroLab'));
        await tester.pumpAndSettle();

        final payload = jsonEncode(<String, Object?>{
          'source': 'macrolab',
          'schemaVersion': 1,
          'bodyWeightKg': 102.0,
          'heightCm': 174.0,
          'bodyFatPercent': 31.0,
          'goal': 'recomposition',
          'muscleLevel': 'beginner',
          'updatedAt': '2026-12-23T09:00:00.000Z',
        });

        await tester.enterText(find.byType(TextField), payload);
        await tester.tap(find.text('Importar y aplicar'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Adaptado a tu perfil de MacroLab: Recomposición · Bajo impacto articular',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Última sincronización MacroLab:'),
          findsOneWidget,
        );

        // Verify WorkoutPage displays the same adaptation banner.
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
                mesocycleRepository: MesocycleRepository(
                  inMemoryMesocycles: const [],
                ),
                userProfileRepository: profileRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Adaptado a tu perfil de MacroLab: Recomposición · Bajo impacto articular',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
