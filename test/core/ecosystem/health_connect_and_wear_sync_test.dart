import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/app.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/ecosystem/health_connect_readiness_service.dart';
import 'package:formlab/core/ecosystem/wear_os_sync_service.dart';
import 'package:formlab/core/l10n/locale_controller.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/features/mobility/data/mobility_repository.dart';
import 'package:formlab/features/mobility/data/mobility_seed.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/today/data/daily_checkin_repository.dart';
import 'package:formlab/features/today/domain/readiness_calculator_service.dart';
import 'package:formlab/features/today/presentation/today_page.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ThemeController system default & persistence', () {
    test(
      'defaults to ThemeMode.system and persists changes in SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final controller = ThemeController();
        expect(controller.themeMode, ThemeMode.system);

        await controller.setThemeMode(ThemeMode.dark);
        expect(controller.themeMode, ThemeMode.dark);

        final reloaded = ThemeController();
        await reloaded.loadSavedTheme();
        expect(reloaded.themeMode, ThemeMode.dark);
      },
    );
  });

  group('HealthConnectReadinessService & ReadinessCalculatorService', () {
    test('returns synced biometrics and infers sleep quality from duration + stages', () async {
      final service = HealthConnectReadinessService(
        fetcher: ({required requestPermissions, required now}) async {
          return HealthConnectSyncResult(
            status: HealthConnectSyncStatus.synced,
            biometrics: HealthConnectBiometrics(
              sleepHours: 8.0,
              deepSleepMinutes: 95,
              remSleepMinutes: 90,
              restingHeartRateBpm: 54,
              hrvRmssdMs: 74,
              syncedAt: now,
            ),
          );
        },
      );

      final result = await service.fetchLatestBiometrics();
      expect(result.isSynced, isTrue);
      expect(result.biometrics!.sleepHours, 8.0);
      expect(result.biometrics!.inferredSleepQuality, 5);
    });

    test(
      'degrades cleanly to unavailable when platform fetcher throws',
      () async {
        final service = HealthConnectReadinessService(
          fetcher: ({required requestPermissions, required now}) {
            throw StateError('Health Connect not installed');
          },
        );

        final result = await service.fetchLatestBiometrics(
          requestPermissions: true,
        );
        expect(result.isSynced, isFalse);
        expect(result.status, HealthConnectSyncStatus.unavailable);
      },
    );

    test(
      'ReadinessCalculatorService adjusts score with RHR and HRV biometrics',
      () {
        const calculator = ReadinessCalculatorService();
        final baseline = calculator.calculate(
          sleepHours: 7.0,
          sleepQuality: 3,
          energyLevel: 3,
          stressLevel: 3,
        );
        final recoveredBiometrics = calculator.calculate(
          sleepHours: 7.0,
          sleepQuality: 3,
          energyLevel: 3,
          stressLevel: 3,
          restingHeartRateBpm: 52,
          hrvRmssdMs: 75,
        );
        final fatiguedBiometrics = calculator.calculate(
          sleepHours: 7.0,
          sleepQuality: 3,
          energyLevel: 3,
          stressLevel: 3,
          restingHeartRateBpm: 76,
          hrvRmssdMs: 28,
        );

        expect(recoveredBiometrics.score, greaterThan(baseline.score));
        expect(fatiguedBiometrics.score, lessThan(baseline.score));
      },
    );
  });

  group('WearSyncPayload & WearOsSyncService', () {
    test(
      'serializes and deserializes WearSyncPayload with schema contract',
      () {
        final payload = WearSyncPayload(
          sessionTitle: 'Torso A',
          currentExerciseIndex: 0,
          updatedAt: DateTime.utc(2026, 12, 23, 8, 30),
          exercises: const <WearExerciseItem>[
            WearExerciseItem(
              exerciseId: 'barbell_bench_press',
              name: 'Press de banca',
              targetSets: 4,
              completedSets: 1,
              targetReps: '8-10',
              weightKg: 60,
              restSeconds: 90,
            ),
          ],
        );

        final rawJson = payload.toJsonString();
        final map = jsonDecode(rawJson) as Map<String, dynamic>;
        expect(map['source'], 'formlab');
        expect(map['schemaVersion'], 1);

        final parsed = WearSyncPayload.fromJsonString(rawJson);
        expect(parsed.sessionTitle, 'Torso A');
        expect(parsed.exercises, hasLength(1));
        expect(parsed.exercises.first.weightKg, 60);
        expect(parsed.exercises.first.completedSets, 1);
      },
    );

    test('WearOsSyncService parses watch completed-set events and degrades gracefully', () async {
      final service = WearOsSyncService();
      addTearDown(service.dispose);
      expect(await service.isWatchConnected(), isFalse);
      expect(
        await service.sendActiveWorkout(
          WearSyncPayload(
            sessionTitle: 'Torso A',
            currentExerciseIndex: 0,
            updatedAt: DateTime.utc(2026, 12, 23, 8, 30),
            exercises: const <WearExerciseItem>[],
          ),
        ),
        isFalse,
      );

      final event = service.parseCompletedSetEvent(
        jsonEncode(<String, Object?>{
          'exerciseId': 'goblet_squat',
          'setNumber': 2,
          'weightKg': 24.0,
          'reps': 10,
          'completedAt': '2026-12-23T09:00:00.000Z',
        }),
      );
      expect(event, isNotNull);
      expect(event!.exerciseId, 'goblet_squat');
      expect(event.setNumber, 2);
      expect(event.reps, 10);

      final watchCompleteEvent = service.parseWatchEvent(
        path: WearOsSyncService.pathWatchEvent,
        rawJson: jsonEncode(<String, Object?>{
          'action': 'complete_set',
          'completedSet': <String, Object?>{
            'exerciseId': 'barbell_bench_press',
            'setNumber': 3,
            'weightKg': 65.0,
            'reps': 8,
            'completedAt': '2026-12-23T09:10:00.000Z',
          },
          'state': <String, Object?>{
            'source': 'formlab',
            'schemaVersion': 1,
            'sessionTitle': 'Torso A',
            'currentExerciseIndex': 0,
            'isFinished': false,
            'updatedAt': '2026-12-23T09:10:00.000Z',
            'exercises': const <Object>[],
          },
        }),
      );
      expect(watchCompleteEvent, isNotNull);
      expect(watchCompleteEvent!.action, WearWatchAction.completeSet);
      expect(watchCompleteEvent.completedSet?.weightKg, 65.0);
      expect(watchCompleteEvent.payload?.sessionTitle, 'Torso A');

      final finishEvent = service.parseWatchEvent(
        path: WearOsSyncService.pathWatchEvent,
        rawJson: jsonEncode(<String, Object?>{'action': 'finish_session'}),
      );
      expect(finishEvent?.action, WearWatchAction.finishSession);
    });
  });

  testWidgets(
    'TodayPage shows Health Connect badge and pre-fills CheckinModalSheet',
    (tester) async {
      final checkinRepo = DailyCheckinRepository(
        inMemoryCheckins: <DailyCheckin>[],
      );
      final routineRepo = RoutineRepository(inMemoryRoutines: <Routine>[]);
      final mobilityRepo = MobilityRepository(
        fallbackRoutines: initialMobilitySeed,
        inMemoryLogs: <MobilityLog>[],
        inMemoryReminder: const MobilityReminderConfig(
          enabled: false,
          hour: 16,
          minute: 0,
        ),
      );
      final healthService = HealthConnectReadinessService(
        fetcher: ({required requestPermissions, required now}) async {
          return HealthConnectSyncResult(
            status: HealthConnectSyncStatus.synced,
            biometrics: HealthConnectBiometrics(
              sleepHours: 8.5,
              deepSleepMinutes: 100,
              remSleepMinutes: 85,
              restingHeartRateBpm: 54,
              hrvRmssdMs: 72,
              syncedAt: now,
            ),
          );
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TodayPage(
              checkinRepository: checkinRepo,
              routineRepository: routineRepo,
              mobilityRepository: mobilityRepo,
              healthConnectService: healthService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sincronizado con Health Connect'), findsOneWidget);
      expect(find.text('8.5 h'), findsOneWidget);

      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar check-in diario'));
      await tester.pumpAndSettle();

      expect(find.text('8.5 h'), findsWidgets);
      await tester.tap(find.text('Guardar check-in'));
      await tester.pumpAndSettle();

      final saved = await checkinRepo.getTodayCheckin();
      expect(saved, isNotNull);
      expect(saved!.sleepHours, 8.5);
    },
  );

  testWidgets(
    'MainShell drawer opens structured Settings submenu directly on chosen section',
    (tester) async {
      final themeController = ThemeController(useInMemoryStore: true);
      final localeController = LocaleController(
        initialOption: AppLocaleOption.spanish,
        useInMemoryStore: true,
      );

      await tester.pumpWidget(
        FormLabApp(
          themeController: themeController,
          localeController: localeController,
        ),
      );
      await tester.pumpAndSettle();

      final scaffoldState = tester.firstState<ScaffoldState>(
        find.byType(Scaffold),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('SUBMENÚ DE AJUSTES'), findsOneWidget);
      await tester.tap(find.text('Integraciones y Wearables'));
      await tester.pumpAndSettle();

      expect(find.text('App compañera Wear OS'), findsOneWidget);
      expect(find.text('Sincronizar Health Connect ahora'), findsOneWidget);
      // Appearance section is hidden when filtered to Integrations.
      expect(find.text('Tema de la aplicación'), findsNothing);
    },
  );
}
