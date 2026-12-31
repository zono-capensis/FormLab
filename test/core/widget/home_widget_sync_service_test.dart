import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/widget/home_widget_sync_service.dart';
import 'package:formlab/features/workout/domain/mesocycle.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';

class _FakeHomeWidgetBridge implements HomeWidgetBridge {
  final Map<String, String> savedValues = <String, String>{};
  int updateCount = 0;
  String? lastProviderName;
  String? lastQualifiedProviderName;

  @override
  Future<void> saveString(String key, String value) async {
    savedValues[key] = value;
  }

  @override
  Future<void> updateAndroidWidget({
    required String providerName,
    required String qualifiedProviderName,
  }) async {
    updateCount++;
    lastProviderName = providerName;
    lastQualifiedProviderName = qualifiedProviderName;
  }
}

void main() {
  // Wednesday, Dec 30, 2026 (Monday was Dec 28, 2026).
  final wednesday = DateTime(2026, 12, 30, 10, 0);

  Routine buildUpperLowerRoutine() {
    return Routine(
      id: 1,
      name: 'Upper / Lower',
      description: '4d balanced split',
      goal: RoutineGoal.hypertrophy,
      daysPerWeek: 4,
      estimatedMinutes: 60,
      isGenerated: true,
      createdAt: DateTime(2026, 12, 1),
      days: const <RoutineDay>[
        RoutineDay(
          dayIndex: 1,
          dayName: 'Torso A',
          exercises: <RoutineExercise>[],
        ),
        RoutineDay(
          dayIndex: 2,
          dayName: 'Pierna A',
          exercises: <RoutineExercise>[],
        ),
        RoutineDay(
          dayIndex: 3,
          dayName: 'Torso B',
          exercises: <RoutineExercise>[],
        ),
        RoutineDay(
          dayIndex: 4,
          dayName: 'Pierna B',
          exercises: <RoutineExercise>[],
        ),
      ],
    );
  }

  group('HomeWidgetSyncService formatting & bridge sync', () {
    test('formats next routine day, active mesocycle week, weekly progress and streak in ES & EN', () {
      final service = HomeWidgetSyncService(bridge: _FakeHomeWidgetBridge());
      final routine = buildUpperLowerRoutine();
      final mesocycle = Mesocycle(
        id: 1,
        name: 'Upper / Lower',
        totalWeeks: 6,
        currentWeek: 2,
        includeDeloadWeek: true,
        startDate: DateTime(2026, 12, 21),
        isActive: true,
      );

      final sessions = <WorkoutSession>[
        // Yesterday (Tuesday) -> Torso A completed
        WorkoutSession(
          id: 2,
          routineDayName: 'Torso A',
          startedAt: DateTime(2026, 12, 29, 17, 0),
          endedAt: DateTime(2026, 12, 29, 18, 0),
          durationSeconds: 3600,
          totalVolume: 3200,
          estimatedCalories: 350,
        ),
        // Monday -> Pierna B completed
        WorkoutSession(
          id: 1,
          routineDayName: 'Pierna B',
          startedAt: DateTime(2026, 12, 28, 17, 0),
          endedAt: DateTime(2026, 12, 28, 18, 0),
          durationSeconds: 3600,
          totalVolume: 4100,
          estimatedCalories: 410,
        ),
      ];

      final es = service.buildSnapshot(
        routines: <Routine>[routine],
        workoutSessions: sessions,
        activeMesocycle: mesocycle,
        languageCode: 'es',
        now: wednesday,
      );

      expect(es.isRestDay, isFalse);
      expect(es.todayRoutineTitle, 'Pierna A');
      expect(es.mesocycleLabel, 'Semana 2 de 6 · Upper / Lower');
      expect(es.weeklyProgressLabel, '2 / 4');
      expect(es.streakDays, 2);
      expect(es.streakLabel, 'Racha 2d');
      expect(es.statusLabel, 'Listo');
      expect(es.ctaLabel, 'Entrenar');

      final en = service.buildSnapshot(
        routines: <Routine>[routine],
        workoutSessions: sessions,
        activeMesocycle: mesocycle,
        languageCode: 'en',
        now: wednesday,
      );

      expect(en.isRestDay, isFalse);
      expect(en.todayRoutineTitle, 'Pierna A');
      expect(en.mesocycleLabel, 'Week 2 of 6 · Upper / Lower');
      expect(en.weeklyProgressLabel, '2 / 4');
      expect(en.streakLabel, '2d streak');
      expect(en.statusLabel, 'Ready');
      expect(en.ctaLabel, 'Train');
    });

    test('shows rest day indicator when already trained today or no routine exists', () {
      final service = HomeWidgetSyncService(bridge: _FakeHomeWidgetBridge());
      final routine = buildUpperLowerRoutine();

      // Trained today
      final doneToday = service.buildSnapshot(
        routines: <Routine>[routine],
        workoutSessions: <WorkoutSession>[
          WorkoutSession(
            id: 1,
            routineDayName: 'Torso A',
            startedAt: DateTime(2026, 12, 30, 8, 0),
            endedAt: DateTime(2026, 12, 30, 9, 0),
            durationSeconds: 3600,
            totalVolume: 2800,
            estimatedCalories: 320,
          ),
        ],
        languageCode: 'es',
        now: wednesday,
      );

      expect(doneToday.isRestDay, isTrue);
      expect(doneToday.todayRoutineTitle, 'Día de descanso');
      expect(doneToday.statusLabel, 'Hecho hoy');
      expect(doneToday.weeklyProgressLabel, '1 / 4');

      // No routines configured at all
      final emptyEn = service.buildSnapshot(
        routines: const <Routine>[],
        workoutSessions: const <WorkoutSession>[],
        languageCode: 'en',
        now: wednesday,
      );

      expect(emptyEn.isRestDay, isTrue);
      expect(emptyEn.todayRoutineTitle, 'Rest day');
      expect(emptyEn.mesocycleLabel, isEmpty);
      expect(emptyEn.weeklyProgressLabel, '0 sess.');
      expect(emptyEn.statusLabel, 'Rest day');
    });

    test(
      'pushes all shared keys and triggers Android widget provider update',
      () async {
        final bridge = _FakeHomeWidgetBridge();
        final service = HomeWidgetSyncService(bridge: bridge);
        final snapshot = service.buildSnapshot(
          routines: <Routine>[buildUpperLowerRoutine()],
          workoutSessions: const <WorkoutSession>[],
          activeMesocycle: Mesocycle(
            id: 1,
            name: 'Upper / Lower',
            totalWeeks: 6,
            currentWeek: 6,
            includeDeloadWeek: true,
            startDate: DateTime(2026, 11, 20),
            isActive: true,
          ),
          languageCode: 'es',
          now: wednesday,
        );

        await service.pushSnapshot(snapshot);

        expect(bridge.updateCount, 1);
        expect(
          bridge.lastProviderName,
          HomeWidgetSyncService.androidProviderName,
        );
        expect(
          bridge.lastQualifiedProviderName,
          HomeWidgetSyncService.qualifiedAndroidProviderName,
        );
        expect(bridge.savedValues[HomeWidgetSnapshot.keyTitle], 'Torso A');
        expect(bridge.savedValues[HomeWidgetSnapshot.keyStatus], 'Descarga');
        expect(
          bridge.savedValues[HomeWidgetSnapshot.keyWeeklyProgress],
          '0 / 4',
        );
        expect(bridge.savedValues[HomeWidgetSnapshot.keyStreak], 'Racha 0d');
        expect(bridge.savedValues[HomeWidgetSnapshot.keyCta], 'Entrenar');
      },
    );

    test('recognizes workout launch URI without colliding with MacroLab profile URI', () {
      expect(
        HomeWidgetSyncService.isWorkoutLaunchUri(
          Uri.parse('formlab://workout'),
        ),
        isTrue,
      );
      expect(
        HomeWidgetSyncService.isWorkoutLaunchUri(
          Uri.parse('formlab://profile?weight=80'),
        ),
        isFalse,
      );
      expect(HomeWidgetSyncService.isWorkoutLaunchUri(null), isFalse);
    });
  });
}
