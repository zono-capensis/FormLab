import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/progress/domain/muscle_recovery_service.dart';
import 'package:formlab/features/progress/presentation/widgets/body_recovery_map_widget.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/widgets/exercise_detail_sheet.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('MuscleRecoveryService', () {
    const service = MuscleRecoveryService();

    test('returns 100% fresh for all 11 muscle zones when no recent sessions exist', () {
      final now = DateTime(2026, 12, 22, 12, 0);
      final report = service.calculate(
        workoutSessions: const <WorkoutSession>[],
        catalog: initialExerciseSeed,
        now: now,
      );

      expect(report.statesByZone.length, BodyMuscleZone.values.length);
      expect(report.freshCount, BodyMuscleZone.values.length);
      expect(report.stateFor(BodyMuscleZone.chest).recoveryPercent, 100);
      expect(
        report.stateFor(BodyMuscleZone.chest).status,
        MuscleRecoveryStatus.fresh,
      );
    });

    test('computes fatigue from effective sets, RIR effort, time decay and excludes warmups', () {
      final now = DateTime(2026, 12, 22, 18, 0);
      final twoHoursAgo = now.subtract(const Duration(hours: 2));

      final recentBenchSession = WorkoutSession(
        routineDayName: 'Push A',
        startedAt: twoHoursAgo.subtract(const Duration(minutes: 45)),
        endedAt: twoHoursAgo,
        durationSeconds: 2700,
        totalVolume: 3000,
        estimatedCalories: 300,
        sets: <WorkoutSet>[
          // Warmup sets must NOT add fatigue or weekly effective sets.
          for (var i = 1; i <= 5; i++)
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: i,
              weightKg: 40,
              reps: 10,
              isCompleted: true,
              setType: WorkoutSetType.warmup,
              rir: 0,
            ),
          // 5 hard working sets at RIR 0 -> chest fatigued (<40%), triceps partially impacted.
          for (var i = 6; i <= 10; i++)
            WorkoutSet(
              exerciseId: 'barbell_bench_press',
              setNumber: i,
              weightKg: 80,
              reps: 8,
              isCompleted: true,
              setType: WorkoutSetType.normal,
              rir: 0,
            ),
        ],
      );

      final report = service.calculate(
        workoutSessions: <WorkoutSession>[recentBenchSession],
        catalog: initialExerciseSeed,
        now: now,
      );

      final chest = report.stateFor(BodyMuscleZone.chest);
      final triceps = report.stateFor(BodyMuscleZone.triceps);
      final quads = report.stateFor(BodyMuscleZone.quads);

      expect(chest.status, MuscleRecoveryStatus.fatigued);
      expect(chest.recoveryPercent, lessThan(40));
      expect(chest.weeklyEffectiveSets, 5); // warmups strictly excluded
      expect(chest.lastTrainedAt, twoHoursAgo);

      // Secondary muscles get partial fatigue (< 100%).
      expect(triceps.recoveryPercent, lessThan(100));
      expect(triceps.recoveryPercent, greaterThan(chest.recoveryPercent));

      // Untrained muscle stays 100% fresh.
      expect(quads.recoveryPercent, 100);
      expect(quads.status, MuscleRecoveryStatus.fresh);

      // Same session evaluated 80 hours later should be mostly recovered.
      final laterReport = service.calculate(
        workoutSessions: <WorkoutSession>[recentBenchSession],
        catalog: initialExerciseSeed,
        now: twoHoursAgo.add(const Duration(hours: 80)),
      );
      expect(
        laterReport.stateFor(BodyMuscleZone.chest).recoveryPercent,
        greaterThan(chest.recoveryPercent),
      );
      expect(
        laterReport.stateFor(BodyMuscleZone.chest).status,
        MuscleRecoveryStatus.fresh,
      );
    });

    test('applies additional fatigue penalty for sore muscles reported in morning check-in', () {
      final now = DateTime(2026, 12, 22, 10, 0);
      final checkin = DailyCheckin(
        checkinDate: '2026-12-22',
        sleepHours: 7.0,
        sleepQuality: 3,
        energyLevel: 3,
        stressLevel: 3,
        soreMuscles: const <String>['Cuádriceps', 'Zona lumbar'],
        readinessScore: 68,
        readinessStatus: ReadinessLevel.moderate,
        createdAt: now,
        updatedAt: now,
      );

      final report = service.calculate(
        workoutSessions: const <WorkoutSession>[],
        catalog: initialExerciseSeed,
        recentCheckins: <DailyCheckin>[checkin],
        now: now,
      );

      final quads = report.stateFor(BodyMuscleZone.quads);
      final back = report.stateFor(BodyMuscleZone.back);

      expect(quads.isReportedSore, isTrue);
      expect(quads.recoveryPercent, 70);
      expect(quads.status, MuscleRecoveryStatus.recovering);

      expect(back.isReportedSore, isTrue);
      expect(back.recoveryPercent, 70);
    });
  });

  group('BodyRecoveryMapWidget & ExerciseVisualGuideWidget UI', () {
    testWidgets(
      'BodyRecoveryMapWidget toggles Front/Back and opens muscle detail sheet on tap',
      (tester) async {
        final now = DateTime(2026, 12, 22, 12, 0);
        const service = MuscleRecoveryService();
        final report = service.calculate(
          workoutSessions: <WorkoutSession>[
            WorkoutSession(
              routineDayName: 'Push',
              startedAt: now.subtract(const Duration(hours: 4)),
              endedAt: now.subtract(const Duration(hours: 3)),
              durationSeconds: 3600,
              totalVolume: 2400,
              estimatedCalories: 300,
              sets: const <WorkoutSet>[
                WorkoutSet(
                  exerciseId: 'barbell_bench_press',
                  setNumber: 1,
                  weightKg: 80,
                  reps: 8,
                  isCompleted: true,
                  rir: 1,
                ),
                WorkoutSet(
                  exerciseId: 'barbell_bench_press',
                  setNumber: 2,
                  weightKg: 80,
                  reps: 8,
                  isCompleted: true,
                  rir: 1,
                ),
                WorkoutSet(
                  exerciseId: 'barbell_bench_press',
                  setNumber: 3,
                  weightKg: 80,
                  reps: 8,
                  isCompleted: true,
                  rir: 0,
                ),
              ],
            ),
          ],
          catalog: initialExerciseSeed,
          now: now,
        );

        BodyMuscleZone? openedZone;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: BodyRecoveryMapWidget(
                  report: report,
                  lowImpactMode: true,
                  onOpenMuscleExercises: (zone) => openedZone = zone,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mapa de recuperación muscular'), findsOneWidget);

        // Tap Chest quick-status chip to open muscle recovery bottom sheet.
        final chestPercent = report
            .stateFor(BodyMuscleZone.chest)
            .recoveryPercent;
        await tester.ensureVisible(find.text('Pecho $chestPercent%'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pecho $chestPercent%'));
        await tester.pumpAndSettle();

        expect(find.text('$chestPercent% recuperado'), findsOneWidget);
        expect(find.text('3 series efectivas (últimos 7d)'), findsOneWidget);
        expect(
          find.text('Filtro de bajo impacto aplicado automáticamente'),
          findsOneWidget,
        );

        await tester.tap(find.text('Ver ejercicios de Pecho'));
        await tester.pumpAndSettle();
        expect(openedZone, BodyMuscleZone.chest);
      },
    );

    testWidgets(
      'ExerciseVisualGuideWidget renders offline vector guide with Pause and Speed controls',
      (tester) async {
        final squat = initialExerciseSeed.firstWhere(
          (e) => e.id == 'barbell_back_squat',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: ExerciseDetailSheet(exercise: squat)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Offline vector guide'), findsOneWidget);
        expect(find.text('Pause'), findsOneWidget);
        expect(find.text('Speed 1x'), findsOneWidget);

        // Toggle pause -> Resume.
        await tester.tap(find.text('Pause'));
        await tester.pumpAndSettle();
        expect(find.text('Resume'), findsOneWidget);

        // Toggle speed -> 0.5x.
        await tester.tap(find.text('Speed 1x'));
        await tester.pumpAndSettle();
        expect(find.text('Speed 0.5x'), findsOneWidget);
      },
    );
  });
}
