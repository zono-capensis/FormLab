import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/progress/data/progress_repository.dart';
import 'package:formlab/features/progress/domain/progress_analytics.dart';
import 'package:formlab/features/progress/domain/progress_analytics_service.dart';
import 'package:formlab/features/progress/presentation/progress_page.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const analytics = ProgressAnalyticsService();
  final referenceNow = DateTime(2026, 12, 18, 18, 0);

  List<WorkoutSession> sampleWorkouts() => <WorkoutSession>[
        WorkoutSession(
          id: 1,
          routineDayName: 'Torso A',
          startedAt: DateTime(2026, 12, 10, 9, 0),
          endedAt: DateTime(2026, 12, 10, 9, 50),
          durationSeconds: 3000,
          totalVolume: 1800,
          estimatedCalories: 280,
          sets: <WorkoutSet>[
            WorkoutSet(
              sessionId: 1,
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 60,
              reps: 10,
              isCompleted: true,
            ),
            WorkoutSet(
              sessionId: 1,
              exerciseId: 'barbell_bench_press',
              setNumber: 2,
              weightKg: 60,
              reps: 10,
              isCompleted: true,
            ),
            WorkoutSet(
              sessionId: 1,
              exerciseId: 'lat_pulldown',
              setNumber: 1,
              weightKg: 50,
              reps: 12,
              isCompleted: true,
            ),
          ],
        ),
        WorkoutSession(
          id: 2,
          routineDayName: 'Torso B',
          startedAt: DateTime(2026, 12, 17, 9, 0),
          endedAt: DateTime(2026, 12, 17, 9, 55),
          durationSeconds: 3300,
          totalVolume: 2400,
          estimatedCalories: 310,
          sets: <WorkoutSet>[
            WorkoutSet(
              sessionId: 2,
              exerciseId: 'barbell_bench_press',
              setNumber: 1,
              weightKg: 75,
              reps: 6,
              isCompleted: true,
            ),
            WorkoutSet(
              sessionId: 2,
              exerciseId: 'barbell_bench_press',
              setNumber: 2,
              weightKg: 75,
              reps: 6,
              isCompleted: true,
            ),
            WorkoutSet(
              sessionId: 2,
              exerciseId: 'barbell_back_squat',
              setNumber: 1,
              weightKg: 100,
              reps: 15,
              isCompleted: true,
            ),
          ],
        ),
      ];

  List<DailyCheckin> sampleCheckins() => <DailyCheckin>[
        DailyCheckin(
          checkinDate: '2026-12-10',
          sleepHours: 5.5,
          sleepQuality: 2,
          energyLevel: 2,
          stressLevel: 4,
          readinessScore: 42,
          readinessStatus: ReadinessLevel.low,
          createdAt: DateTime(2026, 12, 10, 7, 0),
          updatedAt: DateTime(2026, 12, 10, 7, 0),
        ),
        DailyCheckin(
          checkinDate: '2026-12-17',
          sleepHours: 8.0,
          sleepQuality: 5,
          energyLevel: 5,
          stressLevel: 1,
          readinessScore: 95,
          readinessStatus: ReadinessLevel.optimal,
          createdAt: DateTime(2026, 12, 17, 7, 0),
          updatedAt: DateTime(2026, 12, 17, 7, 0),
        ),
        DailyCheckin(
          checkinDate: '2026-12-18',
          sleepHours: 7.5,
          sleepQuality: 4,
          energyLevel: 4,
          stressLevel: 2,
          readinessScore: 84,
          readinessStatus: ReadinessLevel.optimal,
          createdAt: DateTime(2026, 12, 18, 7, 0),
          updatedAt: DateTime(2026, 12, 18, 7, 0),
        ),
      ];

  group('ProgressAnalyticsService', () {
    test('calculates Epley 1RM safely', () {
      expect(
        ProgressAnalyticsService.estimateOneRepMax(weightKg: 100, reps: 1),
        100,
      );
      expect(
        ProgressAnalyticsService.estimateOneRepMax(weightKg: 100, reps: 6),
        closeTo(120.0, 0.01),
      );
      expect(
        ProgressAnalyticsService.estimateOneRepMax(weightKg: 0, reps: 10),
        0,
      );
    });

    test('computes weekly volume, muscle breakdown, PRs, streak and sleep correlation', () {
      final workouts = sampleWorkouts();
      final checkins = sampleCheckins();
      final cardio = <CardioSession>[
        CardioSession(
          type: CardioType.treadmill,
          durationMinutes: 35,
          estimatedCalories: 260,
          createdAt: DateTime(2026, 12, 16, 18, 0),
        ),
      ];
      final mobility = <MobilityLog>[
        MobilityLog(
          routineId: 'desk_neck_traps',
          durationSeconds: 300,
          completedAt: DateTime(2026, 12, 18, 15, 0),
        ),
      ];

      final snapshot = analytics.buildSnapshot(
        range: ProgressTimeRange.days30,
        workoutSessions: workouts,
        cardioSessions: cardio,
        checkins: checkins,
        mobilityLogs: mobility,
        catalog: initialExerciseSeed,
        now: referenceNow,
      );

      expect(snapshot.summary.strengthSessions, 2);
      expect(snapshot.summary.totalVolumeKg, 4200);
      expect(snapshot.summary.cardioMinutes, 35);
      expect(snapshot.summary.mobilityMinutes, 5);
      // Consecutive days: Dec 18, Dec 17, Dec 16 => 3 days streak.
      expect(snapshot.summary.currentStreakDays, 3);
      expect(snapshot.weeklyVolume, hasLength(2));
      expect(snapshot.muscleBreakdown.any((m) => m.muscle == MuscleGroup.chest), isTrue);

      // Sleep / readiness correlation: optimal day avg 2400 vs low day avg 1800.
      expect(snapshot.sleepCorrelation.matchedSessionsCount, 2);
      final optimalBucket = snapshot.sleepCorrelation.byReadiness
          .firstWhere((b) => b.level == ReadinessLevel.optimal);
      final lowBucket = snapshot.sleepCorrelation.byReadiness
          .firstWhere((b) => b.level == ReadinessLevel.low);
      expect(optimalBucket.averageVolumeKg, 2400);
      expect(lowBucket.averageVolumeKg, 1800);

      // Exercise progression and PR for barbell bench press.
      final bench = initialExerciseSeed.firstWhere(
        (e) => e.id == 'barbell_bench_press',
      );
      final report = analytics.buildExerciseProgression(
        exercise: bench,
        workoutSessions: workouts,
        range: ProgressTimeRange.days30,
        now: referenceNow,
      );
      expect(report.hasCurve, isTrue);
      expect(report.personalRecord, isNotNull);
      expect(report.personalRecord!.maxWeightKg, 75);
      expect(report.personalRecord!.bestEstimated1RmKg, closeTo(90.0, 0.01));
    });
  });

  testWidgets('ProgressPage handles empty state gracefully without errors', (
    tester,
  ) async {
    final repo = ProgressRepository(
      inMemoryWorkouts: const <WorkoutSession>[],
      inMemoryCardio: const <CardioSession>[],
      inMemoryCheckins: const <DailyCheckin>[],
      inMemoryMobilityLogs: const <MobilityLog>[],
      inMemoryCatalog: initialExerciseSeed,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProgressPage(repository: repo, now: referenceNow)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Volumen semanal'), findsOneWidget);
    expect(
      find.text(
        'Registra tu primera sesión de fuerza para ver tu tendencia de volumen semanal.',
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text(
        'Registra 2 sesiones de este ejercicio para ver tu curva de progreso.',
      ),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        'Registra 2 sesiones de este ejercicio para ver tu curva de progreso.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ProgressPage renders KPIs, charts, PR badge and toggles correlation view', (
    tester,
  ) async {
    final repo = ProgressRepository(
      inMemoryWorkouts: sampleWorkouts(),
      inMemoryCardio: <CardioSession>[
        CardioSession(
          type: CardioType.treadmill,
          durationMinutes: 40,
          estimatedCalories: 300,
          createdAt: DateTime(2026, 12, 17, 17, 0),
        ),
      ],
      inMemoryCheckins: sampleCheckins(),
      inMemoryMobilityLogs: const <MobilityLog>[],
      inMemoryCatalog: initialExerciseSeed,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProgressPage(repository: repo, now: referenceNow)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4.2k kg'), findsOneWidget);
    expect(find.text('40 min'), findsOneWidget);

    // Switch range filter to 7D (only session 2 with 2.4k kg).
    await tester.tap(find.text('7D'));
    await tester.pumpAndSettle();
    expect(find.text('2.4k kg'), findsOneWidget);

    // Switch back to 30D and scroll to exercise progression PR & sleep card.
    await tester.tap(find.text('30D'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('PR 75 kg'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('PR 75 kg'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Por horas de sueño'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Por horas de sueño'));
    await tester.pumpAndSettle();
    expect(find.text('Sueño > 7.5 h'), findsOneWidget);
  });
}
