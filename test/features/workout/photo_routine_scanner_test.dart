import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/preferences/training_preferences_repository.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/units/weight_unit_formatter.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/photo_routine_scanner_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/presentation/photo_scanner_screen.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('PhotoRoutineScannerService', () {
    final scanner = PhotoRoutineScannerService();

    test('maps outdoor biosaludable park sign text into cardio suggestions and 0kg park exercises', () {
      const parkSignText =
          'PARQUE BIOSALUDABLE: ELÍPTICA, MARCHA, PIERNAS, BRAZOS, POTRO, BARRAS';

      final result = scanner.matchTextToRoutine(
        rawText: parkSignText,
        catalog: initialExerciseSeed,
      );

      expect(result.detectedEnvironment, ExerciseEnvironment.park);

      // Cardio equipment separated cleanly into cardioSuggestions.
      final cardioTypes = result.cardioSuggestions
          .map((c) => c.cardioType)
          .toSet();
      expect(cardioTypes, contains(CardioType.elliptical));
      expect(cardioTypes, contains(CardioType.walk));

      // Strength / calisthenics stations mapped to FormLab catalog with 0 kg default.
      expect(result.exerciseMatches.length, greaterThanOrEqualTo(4));
      final matchedIds = result.exerciseMatches
          .map((m) => m.exercise.id)
          .toSet();
      expect(matchedIds, contains('pull_up')); // BARRAS
      expect(matchedIds, contains('leg_press_45')); // PIERNAS
      expect(
        result.exerciseMatches.every((m) => m.defaultWeightKg == 0.0),
        isTrue,
      );
    });

    test('respects jointSafeMode by replacing high knee-impact barbell squat and parses sets x reps', () {
      const gymRoutineText = '''
      1. Sentadilla con barra 4x8
      2. Press banca 3x10
      3. Caminadora 25 min
      ''';

      final result = scanner.matchTextToRoutine(
        rawText: gymRoutineText,
        catalog: initialExerciseSeed,
        jointSafeMode: true,
      );

      expect(result.detectedEnvironment, ExerciseEnvironment.gym);
      expect(result.cardioSuggestions, hasLength(1));
      expect(result.cardioSuggestions.first.cardioType, CardioType.treadmill);
      expect(result.cardioSuggestions.first.suggestedMinutes, 25);

      expect(result.exerciseMatches, hasLength(2));
      final firstMatch = result.exerciseMatches[0];
      expect(firstMatch.exercise.id, isNot('barbell_back_squat'));
      expect(firstMatch.exercise.impactLevel, ImpactLevel.low);
      expect(firstMatch.adjustedForJointSafety, isTrue);
      expect(firstMatch.targetSets, 4);
      expect(firstMatch.targetReps, '8');

      final secondMatch = result.exerciseMatches[1];
      expect(secondMatch.exercise.id, 'barbell_bench_press');
      expect(secondMatch.targetSets, 3);
      expect(secondMatch.targetReps, '10');
    });

    test('detects pool environment and maps aquatic exercises', () {
      const poolText = 'Piscina: Aqua walking, Aquajogging, Natación suave';

      final result = scanner.matchTextToRoutine(
        rawText: poolText,
        catalog: initialExerciseSeed,
      );

      expect(result.detectedEnvironment, ExerciseEnvironment.pool);
      expect(result.exerciseMatches, hasLength(3));
      expect(
        result.exerciseMatches.every(
          (m) => m.exercise.environment == ExerciseEnvironment.pool,
        ),
        isTrue,
      );
    });
  });

  group('PhotoScannerScreen UI flow', () {
    testWidgets(
      'handles camera permission denial, allows manual park sign paste and saves routine',
      (tester) async {
        final routineRepo = RoutineRepository(inMemoryRoutines: <Routine>[]);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PhotoScannerScreen(
              exerciseRepository: ExerciseRepository(
                fallbackExercises: initialExerciseSeed,
              ),
              routineRepository: routineRepo,
              cardioRepository: CardioRepository(
                inMemorySessions: <CardioSession>[],
              ),
              userProfileRepository: UserProfileRepository(
                inMemoryProfile: const UserBodyProfile(
                  preferJointSafeExercises: true,
                ),
              ),
              imagePathPicker: (_) async =>
                  throw PlatformException(code: 'camera_access_denied'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Denied camera permission shows clear error and opens manual paste box.
        await tester.tap(find.text('Tomar foto'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Se denegó el permiso de cámara'),
          findsOneWidget,
        );

        // Paste park sign text and analyze.
        await tester.enterText(
          find.byType(TextField),
          'ELÍPTICA, MARCHA, PIERNAS, BRAZOS, POTRO, BARRAS',
        );
        await tester.ensureVisible(find.text('Analizar texto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Analizar texto'));
        await tester.pumpAndSettle();

        // Step 2: Review detected cardio & exercises.
        expect(find.text('Equipos de cardio detectados'), findsOneWidget);
        expect(find.text('Entorno: Parque'), findsOneWidget);

        // Create routine saves to RoutineRepository.
        await tester.tap(find.textContaining('Crear rutina'));
        await tester.pumpAndSettle();

        final savedRoutines = await routineRepo.getRoutines();
        expect(savedRoutines, hasLength(1));
        expect(
          savedRoutines.first.days.first.exercises.length,
          greaterThanOrEqualTo(4),
        );
      },
    );

    testWidgets(
      'formats scanned default weights in lb when lb unit is active',
      (tester) async {
        TrainingPreferencesRepository.weightUnitNotifier.value = WeightUnit.lb;
        addTearDown(() {
          TrainingPreferencesRepository.weightUnitNotifier.value =
              WeightUnit.kg;
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PhotoScannerScreen(
              exerciseRepository: ExerciseRepository(
                fallbackExercises: initialExerciseSeed,
              ),
              routineRepository: RoutineRepository(
                inMemoryRoutines: <Routine>[],
              ),
              cardioRepository: CardioRepository(
                inMemorySessions: <CardioSession>[],
              ),
              userProfileRepository: UserProfileRepository(
                inMemoryProfile: const UserBodyProfile(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pegar o escribir texto manualmente'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Press banca 3x10');
        await tester.ensureVisible(find.text('Analizar texto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Analizar texto'));
        await tester.pumpAndSettle();

        // Default gym weight (20 kg) is formatted as 44 lb with `lb` suffix.
        expect(find.text('lb'), findsOneWidget);
        expect(find.text('44'), findsOneWidget);
      },
    );
  });
}
