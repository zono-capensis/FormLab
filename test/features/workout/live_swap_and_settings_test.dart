import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/features/settings/presentation/settings_page.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/active_workout_screen.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'ActiveWorkoutScreen swaps exercise live and updates saved routine when chosen',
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
            targetSets: 3,
            targetReps: '8-10',
            restSeconds: 90,
            exercise: bench,
          ),
        ],
      );
      final routine = Routine(
        id: 1,
        name: 'Torso / Pierna',
        description: 'Plan prueba',
        goal: RoutineGoal.hypertrophy,
        daysPerWeek: 4,
        estimatedMinutes: 60,
        isGenerated: false,
        createdAt: DateTime.utc(2026, 12, 18),
        days: <RoutineDay>[day],
      );

      final routineRepo = RoutineRepository(
        inMemoryRoutines: <Routine>[routine],
      );
      final exerciseRepo = ExerciseRepository(
        fallbackExercises: initialExerciseSeed,
      );
      final sessionRepo = WorkoutSessionRepository(
        inMemorySessions: <WorkoutSession>[],
      );
      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(useInMemoryStore: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ActiveWorkoutScreen(
            routine: routine,
            routineDay: day,
            routineRepository: routineRepo,
            exerciseRepository: exerciseRepo,
            sessionRepository: sessionRepo,
            coachService: coach,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap "Cambiar" on bench press.
      await tester.tap(find.text('Cambiar').first);
      await tester.pumpAndSettle();
      expect(find.text('REEMPLAZO EN VIVO · OFFLINE'), findsOneWidget);

      // Switch reason to "Menor fatiga" and scope to "Actualizar en la rutina".
      await tester.tap(find.text('Menor fatiga'));
      await tester.tap(find.text('Actualizar en la rutina'));
      await tester.pumpAndSettle();

      // Confirm first replacement suggestion.
      await tester.tap(find.text('Usar reemplazo').first);
      await tester.pumpAndSettle();

      // Bench press replaced in active workout AND updated in RoutineRepository.
      expect(find.text('Press de banca plano con barra'), findsNothing);
      final updatedRoutine = await routineRepo.getRoutineById(1);
      expect(
        updatedRoutine!.days.first.exercises.first.exerciseId,
        isNot('barbell_bench_press'),
      );
    },
  );

  testWidgets('SettingsPage saves and clears BYOK Gemini API Key locally', (
    tester,
  ) async {
    final aiSettings = AiSettingsRepository(useInMemoryStore: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsPage(
          themeController: ThemeController(),
          aiSettingsRepository: aiSettings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Modo offline'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Modo offline'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byType(TextField),
      'fake-user-key-for-widget-test',
    );
    await tester.scrollUntilVisible(
      find.text('Guardar clave'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar clave'));
    await tester.pumpAndSettle();

    expect(await aiSettings.getGeminiApiKey(), 'fake-user-key-for-widget-test');
    expect(find.text('Configurada'), findsOneWidget);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(await aiSettings.getGeminiApiKey(), isNull);
    expect(find.text('Modo offline'), findsOneWidget);
  });
}
