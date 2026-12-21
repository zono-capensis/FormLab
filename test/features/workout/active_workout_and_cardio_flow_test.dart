import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/active_workout_screen.dart';
import 'package:formlab/features/workout/presentation/cardio_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'ActiveWorkoutScreen displays ghost history, starts rest timer, opens technique and saves summary',
    (tester) async {
      final bench = initialExerciseSeed.firstWhere(
        (e) => e.id == 'barbell_bench_press',
      );
      final previousSession = WorkoutSession(
        id: 1,
        routineDayName: 'Torso A',
        startedAt: DateTime.utc(2026, 12, 11, 9, 0),
        endedAt: DateTime.utc(2026, 12, 11, 9, 45),
        durationSeconds: 2700,
        totalVolume: 600,
        estimatedCalories: 240,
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

      final sessionRepo = WorkoutSessionRepository(
        inMemorySessions: <WorkoutSession>[previousSession],
      );
      final exerciseRepo = ExerciseRepository(
        fallbackExercises: initialExerciseSeed,
      );

      final day = RoutineDay(
        dayIndex: 1,
        dayName: 'Torso A',
        exercises: <RoutineExercise>[
          RoutineExercise(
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

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ActiveWorkoutScreen(
            routineDay: day,
            sessionRepository: sessionRepo,
            exerciseRepository: exerciseRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifies ghost history reference from previous session.
      expect(find.text('Últ: 60 kg × 10'), findsWidgets);

      // Complete first set (auto-commits ghost defaults 60 kg × 10) and starts rest timer.
      await tester.tap(find.byTooltip('Completar serie').first);
      await tester.pump();
      expect(find.text('Descanso activo'), findsOneWidget);
      expect(find.text('-15s'), findsOneWidget);
      expect(find.text('+15s'), findsOneWidget);
      expect(find.text('Omitir'), findsOneWidget);

      // Open ExerciseDetailSheet without losing session progress.
      await tester.tap(find.byTooltip('Ver postura y técnica'));
      await tester.pumpAndSettle();
      expect(find.text('GUÍA DE POSTURA Y TÉCNICA'), findsOneWidget);

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();

      // Finish workout and inspect summary dialog.
      await tester.tap(find.text('Terminar'));
      await tester.pumpAndSettle();
      expect(find.text('¡Entrenamiento guardado!'), findsOneWidget);
      expect(find.text('600 kg'), findsOneWidget);

      final stored = await sessionRepo.getRecentSessions();
      expect(stored, hasLength(2));
      expect(stored.first.totalVolume, 600);
    },
  );

  testWidgets('CardioPage estimates MET calories and saves recent session', (
    tester,
  ) async {
    final cardioRepo = CardioRepository(
      inMemorySessions: <CardioSession>[],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CardioPage(cardioRepository: cardioRepo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Registrar sesión de cardio'), findsOneWidget);

    await tester.ensureVisible(find.text('Guardar sesión de cardio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar sesión de cardio'));
    await tester.pumpAndSettle();

    final saved = await cardioRepo.getRecentCardioSessions();
    expect(saved, hasLength(1));
    expect(saved.first.type, CardioType.treadmill);
    expect(saved.first.estimatedCalories, greaterThan(100));

    await tester.ensureVisible(find.text('Sesiones recientes'));
    await tester.pumpAndSettle();
    expect(find.text('30 min'), findsWidgets);
  });
}
