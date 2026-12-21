import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/ecosystem/ecosystem_sync_service.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('MacroLab JSON export contract', () {
    test('always includes source="formlab", schemaVersion=1 and full schema keys on rest days', () async {
      final service = EcosystemSyncService(
        inMemoryHealthConnectEnabled: false,
      );

      final export = await service.buildDailyExport(
        date: DateTime(2026, 12, 20, 10, 0),
        overrideWorkouts: const <WorkoutSession>[],
        overrideCardio: const <CardioSession>[],
        overrideMobility: const <MobilityLog>[],
      );

      final decoded = jsonDecode(export.toPrettyJson()) as Map<String, dynamic>;

      expect(decoded['source'], 'formlab');
      expect(decoded['schemaVersion'], 1);
      expect(
        decoded.keys.toSet(),
        containsAll(<String>{
          'source',
          'schemaVersion',
          'fecha',
          'tipoEntreno',
          'duracionMinutos',
          'volumenKg',
          'caloriasEstimadas',
          'readinessScore',
        }),
      );
      expect(decoded['fecha'], '2026-12-20');
      expect(decoded['tipoEntreno'], 'descanso');
      expect(decoded['duracionMinutos'], 0);
      expect(decoded['volumenKg'], 0.0);
      expect(decoded['caloriasEstimadas'], 0);
      expect(decoded['readinessScore'], isNull);
    });

    test('classifies tipoEntreno across fuerza, cardio, movilidad and fuerza_y_cardio while preserving contract metadata', () async {
      final service = EcosystemSyncService(
        inMemoryHealthConnectEnabled: false,
      );
      final day = DateTime(2026, 12, 20, 9, 0);

      final strengthOnly = await service.buildDailyExport(
        date: day,
        overrideWorkouts: <WorkoutSession>[
          WorkoutSession(
            routineDayName: 'Push A',
            startedAt: day,
            endedAt: day.add(const Duration(minutes: 50)),
            durationSeconds: 3000,
            totalVolume: 4123.456,
            estimatedCalories: 310,
          ),
        ],
      );
      final strengthJson =
          jsonDecode(strengthOnly.toPrettyJson()) as Map<String, dynamic>;
      expect(strengthJson['source'], 'formlab');
      expect(strengthJson['schemaVersion'], 1);
      expect(strengthJson['tipoEntreno'], 'fuerza');
      expect(strengthJson['duracionMinutos'], 50);
      expect(strengthJson['volumenKg'], 4123.5);
      expect(strengthJson['caloriasEstimadas'], 310);

      final cardioOnly = await service.buildDailyExport(
        date: day,
        overrideCardio: <CardioSession>[
          CardioSession(
            type: CardioType.walk,
            durationMinutes: 35,
            estimatedCalories: 190,
            createdAt: day,
          ),
        ],
      );
      final cardioJson =
          jsonDecode(cardioOnly.toPrettyJson()) as Map<String, dynamic>;
      expect(cardioJson['source'], 'formlab');
      expect(cardioJson['schemaVersion'], 1);
      expect(cardioJson['tipoEntreno'], 'cardio');
      expect(cardioJson['duracionMinutos'], 35);
      expect(cardioJson['caloriasEstimadas'], 190);

      final mobilityOnly = await service.buildDailyExport(
        date: day,
        overrideMobility: <MobilityLog>[
          MobilityLog(
            routineId: 'desk_neck_traps',
            durationSeconds: 420,
            completedAt: day,
          ),
        ],
      );
      final mobilityJson =
          jsonDecode(mobilityOnly.toPrettyJson()) as Map<String, dynamic>;
      expect(mobilityJson['source'], 'formlab');
      expect(mobilityJson['schemaVersion'], 1);
      expect(mobilityJson['tipoEntreno'], 'movilidad');
      expect(mobilityJson['duracionMinutos'], 7);
    });

    test('exports persisted SQLite workouts, cardio and check-in strictly for the requested date', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final targetDay = DateTime(2026, 12, 20, 8, 0);
      final otherDay = DateTime(2026, 12, 19, 8, 0);

      await db.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Torso A',
          startedAt: targetDay,
          endedAt: targetDay.add(const Duration(minutes: 40)),
          durationSeconds: 2400,
          totalVolume: 2500.25,
          estimatedCalories: 260,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 60,
            reps: 10,
            isCompleted: true,
            completedAt: targetDay.add(const Duration(minutes: 5)),
          ),
        ],
      );
      await db.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Pierna Ayer',
          startedAt: otherDay,
          endedAt: otherDay.add(const Duration(minutes: 60)),
          durationSeconds: 3600,
          totalVolume: 5000,
          estimatedCalories: 400,
        ),
        const <WorkoutSet>[],
      );
      await db.saveCardioSession(
        CardioSession(
          type: CardioType.treadmill,
          durationMinutes: 20,
          estimatedCalories: 165,
          createdAt: targetDay.add(const Duration(hours: 2)),
        ),
      );
      await db.upsertDailyCheckin(
        DailyCheckin(
          checkinDate: '2026-12-20',
          sleepHours: 7.8,
          sleepQuality: 4,
          energyLevel: 4,
          stressLevel: 2,
          readinessScore: 84,
          readinessStatus: ReadinessLevel.optimal,
          createdAt: targetDay,
          updatedAt: targetDay,
        ),
      );

      final service = EcosystemSyncService(database: db);
      final export = await service.buildDailyExport(date: targetDay);
      final decoded = jsonDecode(export.toPrettyJson()) as Map<String, dynamic>;

      expect(decoded['source'], 'formlab');
      expect(decoded['schemaVersion'], 1);
      expect(decoded['fecha'], '2026-12-20');
      expect(decoded['tipoEntreno'], 'fuerza_y_cardio');
      expect(decoded['duracionMinutos'], 60);
      expect(decoded['volumenKg'], 2500.3);
      expect(decoded['caloriasEstimadas'], 425);
      expect(decoded['readinessScore'], 84);
    });
  });

  group('ChefLab Deep Link URI contract', () {
    test('formats cheflab://recipes URI with required query parameters and trims workout_type', () {
      final service = EcosystemSyncService(
        inMemoryHealthConnectEnabled: false,
      );

      final uri = service.buildChefLabPostWorkoutUri(
        caloriesBurned: 420,
        workoutType: '  fuerza_y_cardio  ',
      );

      expect(uri.scheme, 'cheflab');
      expect(uri.host, 'recipes');
      expect(uri.queryParameters['filter'], 'high_protein');
      expect(uri.queryParameters['post_workout'], 'true');
      expect(uri.queryParameters['kcal_burned'], '420');
      expect(uri.queryParameters['workout_type'], 'fuerza_y_cardio');
      expect(
        uri.toString(),
        'cheflab://recipes?filter=high_protein&post_workout=true&kcal_burned=420&workout_type=fuerza_y_cardio',
      );
    });

    test('falls back to 350 kcal and omits workout_type when blank or zero', () {
      final service = EcosystemSyncService(
        inMemoryHealthConnectEnabled: false,
      );

      final uri = service.buildChefLabPostWorkoutUri(
        caloriesBurned: 0,
        workoutType: '   ',
      );

      expect(uri.scheme, 'cheflab');
      expect(uri.host, 'recipes');
      expect(uri.queryParameters['kcal_burned'], '350');
      expect(uri.queryParameters.containsKey('workout_type'), isFalse);
      expect(
        service.buildChefLabFallbackPrompt(caloriesBurned: -10),
        'Receta alta en proteína para post-entreno (~350 kcal quemadas)',
      );
    });

    test('reports launched=true on success and degrades gracefully when launcher throws', () async {
      Uri? launchedUri;
      final successService = EcosystemSyncService(
        uriLauncher: (uri) async {
          launchedUri = uri;
          return true;
        },
        inMemoryHealthConnectEnabled: false,
      );

      final ok = await successService.openChefLabPostWorkout(
        caloriesBurned: 380,
        workoutType: 'fuerza',
      );
      expect(ok.launched, isTrue);
      expect(launchedUri, ok.deepLinkUri);
      expect(ok.deepLinkUri.scheme, 'cheflab');

      final failingService = EcosystemSyncService(
        uriLauncher: (_) async => throw StateError('No activity found'),
        inMemoryHealthConnectEnabled: false,
      );

      final failed = await failingService.openChefLabPostWorkout(
        caloriesBurned: 380,
      );
      expect(failed.launched, isFalse);
      expect(failed.deepLinkUri.scheme, 'cheflab');
      expect(failed.fallbackPrompt, contains('380 kcal'));
    });
  });
}
