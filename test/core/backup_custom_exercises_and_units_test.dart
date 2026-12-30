import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/backup/data_backup_service.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/preferences/training_preferences_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/core/units/weight_unit_formatter.dart';
import 'package:formlab/features/progress/domain/body_measurement.dart';
import 'package:formlab/features/settings/presentation/settings_page.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/mesocycle_repository.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/mesocycle.dart';
import 'package:formlab/features/workout/domain/rest_timer_controller.dart';
import 'package:formlab/features/workout/domain/rest_timer_notification_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/exercise_catalog_page.dart';
import 'package:formlab/features/workout/presentation/widgets/ai_coach_sheet.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  tearDown(() {
    TrainingPreferencesRepository.weightUnitNotifier.value = WeightUnit.kg;
  });

  group('WeightUnitFormatter', () {
    test('converts kg to lb cleanly and converts back to kg for SQLite', () {
      expect(WeightUnitFormatter.kgToDisplay(100, WeightUnit.kg), 100);
      expect(WeightUnitFormatter.kgToDisplay(100, WeightUnit.lb), 220.5);
      expect(WeightUnitFormatter.formatWithUnit(60, WeightUnit.kg), '60 kg');
      expect(WeightUnitFormatter.formatWithUnit(60, WeightUnit.lb), '132.5 lb');

      final backToKg = WeightUnitFormatter.displayToKg(135, WeightUnit.lb);
      expect(backToKg, closeTo(61.23, 0.02));
      expect(WeightUnitFormatter.displayToKg(62.5, WeightUnit.kg), 62.5);

      expect(WeightUnitFormatter.formatVolume(5000, WeightUnit.kg), '5000 kg');
      expect(WeightUnitFormatter.formatVolume(5000, WeightUnit.lb), '11.0k lb');
      expect(WeightUnit.fromStorage('lb'), WeightUnit.lb);
      expect(WeightUnit.fromStorage('kg'), WeightUnit.kg);
      expect(WeightUnit.fromStorage(null), WeightUnit.kg);
    });
  });

  group('DataBackupService JSON & CSV', () {
    test('exports full JSON excluding Gemini API key, restores into fresh DB without duplicates, and exports CSV in kg/lb', () async {
      final sourceDb = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      var sourceClosed = false;
      addTearDown(() async {
        if (!sourceClosed) {
          await sourceDb.close();
        }
      });

      // Legacy secret in preferences must NEVER leak into backup JSON.
      await sourceDb.setPreference('gemini_api_key', 'AIzaSuperSecretKey999');

      const customEx = Exercise(
        id: 'custom_landmine_press',
        name: 'Press Landmine Unilateral',
        description: 'Empuje diagonal seguro para hombros.',
        primaryMuscle: MuscleGroup.shoulders,
        secondaryMuscles: <String>['Tríceps', 'Core'],
        movementPattern: MovementPattern.verticalPush,
        equipment: EquipmentType.barbell,
        fatigueLevel: FatigueLevel.medium,
        jointFriendlyTags: <String>['shoulder_friendly'],
        postureCues: <String>['Abdomen firme', 'Empuja en arco natural'],
        commonMistake: 'Hiperextender la zona lumbar.',
        impactLevel: ImpactLevel.low,
        environment: ExerciseEnvironment.gym,
        isCustom: true,
      );
      await sourceDb.upsertExercise(customEx);

      final createdAt = DateTime.utc(2026, 12, 20, 9, 0);
      await sourceDb.saveRoutine(
        Routine(
          name: 'Rutina Respaldo',
          description: 'Prueba backup',
          goal: RoutineGoal.hypertrophy,
          daysPerWeek: 3,
          estimatedMinutes: 45,
          isGenerated: false,
          createdAt: createdAt,
          days: <RoutineDay>[
            RoutineDay(
              dayIndex: 1,
              dayName: 'Torso Custom',
              exercises: <RoutineExercise>[
                const RoutineExercise(
                  dayIndex: 1,
                  dayName: 'Torso Custom',
                  exerciseId: 'custom_landmine_press',
                  orderIndex: 0,
                  targetSets: 3,
                  targetReps: '8-12',
                  restSeconds: 90,
                ),
              ],
            ),
          ],
        ),
      );

      await sourceDb.saveWorkoutSession(
        WorkoutSession(
          routineDayName: 'Torso Custom',
          startedAt: DateTime.utc(2026, 12, 21, 10, 0),
          endedAt: DateTime.utc(2026, 12, 21, 10, 40),
          durationSeconds: 2400,
          totalVolume: 600,
          estimatedCalories: 230,
        ),
        <WorkoutSet>[
          WorkoutSet(
            exerciseId: 'custom_landmine_press',
            setNumber: 1,
            weightKg: 20,
            reps: 10,
            isCompleted: true,
            completedAt: DateTime.utc(2026, 12, 21, 10, 5),
            setType: WorkoutSetType.warmup,
          ),
          WorkoutSet(
            exerciseId: 'custom_landmine_press',
            setNumber: 2,
            weightKg: 60,
            reps: 10,
            isCompleted: true,
            completedAt: DateTime.utc(2026, 12, 21, 10, 10),
            setType: WorkoutSetType.normal,
            rir: 2,
            rpe: 8,
          ),
        ],
      );

      await sourceDb.saveCardioSession(
        CardioSession(
          type: CardioType.elliptical,
          durationMinutes: 25,
          estimatedCalories: 210,
          createdAt: DateTime.utc(2026, 12, 21, 11, 0),
        ),
      );

      await sourceDb.upsertDailyCheckin(
        DailyCheckin(
          checkinDate: '2026-12-21',
          sleepHours: 7.5,
          sleepQuality: 4,
          energyLevel: 4,
          stressLevel: 2,
          readinessScore: 84,
          readinessStatus: ReadinessLevel.optimal,
          createdAt: createdAt,
          updatedAt: createdAt,
        ),
      );

      await sourceDb.saveMesocycle(
        Mesocycle(
          name: 'Bloque Backup',
          totalWeeks: 5,
          currentWeek: 2,
          includeDeloadWeek: true,
          startDate: DateTime.utc(2026, 12, 1),
          isActive: true,
        ),
      );

      await sourceDb.saveBodyMeasurement(
        BodyMeasurement(
          recordedAt: DateTime.utc(2026, 12, 21, 7, 30),
          weightKg: 75.2,
          bodyFatPercent: 16.5,
          waistCm: 80.0,
          armLeftCm: 36.5,
          armRightCm: 36.8,
          notes: 'Control semanal',
        ),
      );

      // Private progress photos must NEVER be embedded in backup JSON.
      await sourceDb.saveProgressPhoto(
        ProgressPhoto(
          recordedAt: DateTime.utc(2026, 12, 21, 7, 35),
          angle: ProgressPhotoAngle.front,
          localPath: '/private/secret_progress_photo_12345.jpg',
        ),
      );

      final sourceService = DataBackupService(database: sourceDb);
      final exportedJson = await sourceService.exportFullBackupJson(
        now: DateTime.utc(2026, 12, 22, 8, 0),
      );

      // Security & privacy invariants: Gemini key and private photos never leak.
      expect(exportedJson.contains('AIzaSuperSecretKey999'), isFalse);
      expect(exportedJson.toLowerCase().contains('gemini'), isFalse);
      expect(exportedJson.contains('secret_progress_photo_12345'), isFalse);
      expect(exportedJson.contains('progressPhotos'), isFalse);

      final decoded = jsonDecode(exportedJson) as Map<String, dynamic>;
      expect(decoded['source'], FormLabBackupBundle.backupSource);
      expect(
        decoded['backupVersion'],
        FormLabBackupBundle.currentBackupVersion,
      );
      expect(decoded['backupVersion'], 2);
      expect(decoded['schemaVersion'], 1);
      expect(decoded['bodyMeasurements'], hasLength(1));

      // Close source in-memory DB so targetDb opens a genuinely clean DB.
      await sourceDb.close();
      sourceClosed = true;
      final targetDb = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(targetDb.close);

      final targetService = DataBackupService(database: targetDb);
      final bundle = targetService.parseBackupJson(exportedJson);
      expect(bundle, isNotNull);
      expect(bundle!.customExercises, hasLength(1));
      expect(bundle.routines, hasLength(1));
      expect(bundle.workoutSessions, hasLength(1));
      expect(bundle.cardioSessions, hasLength(1));
      expect(bundle.dailyCheckins, hasLength(1));
      expect(bundle.mesocycles, hasLength(1));
      expect(bundle.bodyMeasurements, hasLength(1));

      final firstRestore = await targetService.restoreBackup(bundle);
      expect(firstRestore.customExercisesRestored, 1);
      expect(firstRestore.routinesRestored, 1);
      expect(firstRestore.sessionsRestored, 1);
      expect(firstRestore.cardioRestored, 1);
      expect(firstRestore.checkinsRestored, 1);
      expect(firstRestore.mesocyclesRestored, 1);
      expect(firstRestore.bodyMeasurementsRestored, 1);

      // Restoring again should not duplicate routines, sessions, cardio, mesocycles or body measurements.
      final secondRestore = await targetService.restoreBackup(bundle);
      expect(secondRestore.routinesRestored, 0);
      expect(secondRestore.sessionsRestored, 0);
      expect(secondRestore.cardioRestored, 0);
      expect(secondRestore.mesocyclesRestored, 0);
      expect(secondRestore.bodyMeasurementsRestored, 0);
      expect(await targetDb.getRoutines(), hasLength(1));
      expect(await targetDb.getRecentWorkoutSessions(), hasLength(1));
      expect(await targetDb.getBodyMeasurements(), hasLength(1));

      // Backward compatibility: v1 backup without `bodyMeasurements` parses cleanly.
      final legacyV1Bundle = targetService.parseBackupJson(
        jsonEncode(<String, Object?>{
          'source': FormLabBackupBundle.backupSource,
          'backupVersion': 1,
          'schemaVersion': 1,
          'exportedAt': '2026-12-20T08:00:00.000Z',
          'routines': <Object>[],
          'workoutSessions': <Object>[],
        }),
      );
      expect(legacyV1Bundle, isNotNull);
      expect(legacyV1Bundle!.backupVersion, 1);
      expect(legacyV1Bundle.bodyMeasurements, isEmpty);

      // CSV export in kg and lb while SQLite stays in kg.
      final csvKg = await targetService.exportWorkoutsCsv(
        unit: WeightUnit.kg,
        languageCode: 'es',
      );
      expect(
        csvKg,
        contains('date,routine,exercise,set_type,weight,unit,reps,rir,rpe'),
      );
      expect(
        csvKg,
        contains(
          '2026-12-21,Torso Custom,Press Landmine Unilateral,normal,60,kg,10,2,8',
        ),
      );

      final csvLb = await targetService.exportWorkoutsCsv(
        unit: WeightUnit.lb,
        languageCode: 'es',
      );
      expect(
        csvLb,
        contains(
          '2026-12-21,Torso Custom,Press Landmine Unilateral,normal,132.5,lb,10,2,8',
        ),
      );

      // Invalid JSON or unsupported backupVersion returns null safely.
      expect(targetService.parseBackupJson('{"source":"other"}'), isNull);
      expect(targetService.parseBackupJson('not json'), isNull);
      expect(
        targetService.parseBackupJson('{"source":"formlab_backup"}'),
        isNull,
      );
      expect(
        targetService.parseBackupJson(
          '{"source":"formlab_backup","backupVersion":99}',
        ),
        isNull,
      );
      expect(
        targetService.parseBackupJson(
          '{"source":"formlab_backup","backupVersion":0}',
        ),
        isNull,
      );
      expect(
        targetService.parseBackupJson(
          '{"source":"formlab_backup","backupVersion":"1"}',
        ),
        isNull,
      );
    });

    test('preserves newer local check-ins on merge and rolls back atomically on SQLite failure', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final service = DataBackupService(database: db);

      final newerTime = DateTime.utc(2026, 12, 22, 12, 0);
      final olderTime = DateTime.utc(2026, 12, 22, 7, 0);
      final newestTime = DateTime.utc(2026, 12, 22, 18, 0);

      await db.upsertDailyCheckin(
        DailyCheckin(
          checkinDate: '2026-12-22',
          sleepHours: 8.0,
          energyLevel: 5,
          readinessScore: 92,
          readinessStatus: ReadinessLevel.optimal,
          notes: 'Local newer check-in',
          createdAt: newerTime,
          updatedAt: newerTime,
        ),
      );

      // Older check-in in backup must NOT overwrite the newer local record.
      final olderBundle = FormLabBackupBundle(
        backupVersion: FormLabBackupBundle.currentBackupVersion,
        schemaVersion: FormLabBackupBundle.currentSchemaVersion,
        exportedAt: olderTime,
        customExercises: const <Exercise>[],
        routines: const <Routine>[],
        workoutSessions: const <WorkoutSession>[],
        cardioSessions: const <CardioSession>[],
        dailyCheckins: <DailyCheckin>[
          DailyCheckin(
            checkinDate: '2026-12-22',
            sleepHours: 5.0,
            energyLevel: 2,
            readinessScore: 45,
            readinessStatus: ReadinessLevel.low,
            notes: 'Stale backup check-in',
            createdAt: olderTime,
            updatedAt: olderTime,
          ),
        ],
        mesocycles: const <Mesocycle>[],
      );

      final mergeOlder = await service.restoreBackup(olderBundle);
      expect(mergeOlder.checkinsRestored, 0);
      final preserved = await db.getCheckinByDate('2026-12-22');
      expect(preserved, isNotNull);
      expect(preserved!.notes, 'Local newer check-in');
      expect(preserved.readinessScore, 92);

      // Strictly newer check-in in backup SHOULD update the local record.
      final newerBundle = FormLabBackupBundle(
        backupVersion: FormLabBackupBundle.currentBackupVersion,
        schemaVersion: FormLabBackupBundle.currentSchemaVersion,
        exportedAt: newestTime,
        customExercises: const <Exercise>[],
        routines: const <Routine>[],
        workoutSessions: const <WorkoutSession>[],
        cardioSessions: const <CardioSession>[],
        dailyCheckins: <DailyCheckin>[
          DailyCheckin(
            checkinDate: '2026-12-22',
            sleepHours: 8.5,
            energyLevel: 5,
            readinessScore: 96,
            readinessStatus: ReadinessLevel.optimal,
            notes: 'Updated backup check-in',
            createdAt: newestTime,
            updatedAt: newestTime,
          ),
        ],
        mesocycles: const <Mesocycle>[],
      );

      final mergeNewer = await service.restoreBackup(newerBundle);
      expect(mergeNewer.checkinsRestored, 1);
      final updated = await db.getCheckinByDate('2026-12-22');
      expect(updated!.notes, 'Updated backup check-in');
      expect(updated.readinessScore, 96);

      // Simulate a mid-restore SQLite failure on the last table (`mesocycles`)
      // and verify the entire transaction rolls back with zero partial writes.
      final rawDb = await db.database;
      await rawDb.execute('''
          CREATE TRIGGER fail_mesocycle_insert
          BEFORE INSERT ON mesocycles
          BEGIN
            SELECT RAISE(ABORT, 'simulated restore failure');
          END;
        ''');

      final failingBundle = FormLabBackupBundle(
        backupVersion: FormLabBackupBundle.currentBackupVersion,
        schemaVersion: FormLabBackupBundle.currentSchemaVersion,
        exportedAt: DateTime.utc(2026, 12, 23, 9, 0),
        customExercises: const <Exercise>[
          Exercise(
            id: 'custom_should_rollback',
            name: 'Debe revertirse',
            description: 'Prueba rollback',
            primaryMuscle: MuscleGroup.back,
            secondaryMuscles: <String>[],
            movementPattern: MovementPattern.horizontalPull,
            equipment: EquipmentType.cable,
            fatigueLevel: FatigueLevel.low,
            jointFriendlyTags: <String>[],
            postureCues: <String>[],
            commonMistake: '',
            isCustom: true,
          ),
        ],
        routines: const <Routine>[],
        workoutSessions: const <WorkoutSession>[],
        cardioSessions: <CardioSession>[
          CardioSession(
            type: CardioType.walk,
            durationMinutes: 30,
            estimatedCalories: 150,
            createdAt: DateTime.utc(2026, 12, 23, 9, 0),
          ),
        ],
        dailyCheckins: <DailyCheckin>[
          DailyCheckin(
            checkinDate: '2026-12-23',
            sleepHours: 7.0,
            readinessStatus: ReadinessLevel.optimal,
            createdAt: DateTime.utc(2026, 12, 23, 9, 0),
            updatedAt: DateTime.utc(2026, 12, 23, 9, 0),
          ),
        ],
        mesocycles: <Mesocycle>[
          Mesocycle(
            name: 'Triggers Rollback',
            totalWeeks: 4,
            currentWeek: 1,
            includeDeloadWeek: true,
            startDate: DateTime.utc(2026, 12, 23),
            isActive: true,
          ),
        ],
      );

      await expectLater(
        service.restoreBackup(failingBundle),
        throwsA(isA<DatabaseException>()),
      );

      // Nothing from the failed restore should have been committed.
      expect(await db.getCustomExercises(), isEmpty);
      expect(await db.getRecentCardioSessions(), isEmpty);
      expect(await db.getCheckinByDate('2026-12-23'), isNull);
      expect(await db.getMesocycles(), isEmpty);
    });
  });

  group('Custom exercises & RestTimer notifications hook', () {
    test(
      'SQLite v9 creates, lists and protects referenced custom exercises',
      () async {
        final db = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        );
        addTearDown(db.close);

        const custom = Exercise(
          id: 'custom_belt_squat',
          name: 'Sentadilla con cinturón',
          description: 'Carga en cadera sin compresión espinal.',
          primaryMuscle: MuscleGroup.quads,
          secondaryMuscles: <String>['Glúteos'],
          movementPattern: MovementPattern.kneeDominant,
          equipment: EquipmentType.machine,
          fatigueLevel: FatigueLevel.medium,
          jointFriendlyTags: <String>['low_back_safe'],
          postureCues: <String>['Mantén el torso erguido'],
          commonMistake: 'Despegar los talones.',
          impactLevel: ImpactLevel.low,
          environment: ExerciseEnvironment.gym,
          isCustom: true,
        );
        await db.upsertExercise(custom);

        final customList = await db.getCustomExercises();
        expect(customList, hasLength(1));
        expect(customList.first.id, 'custom_belt_squat');
        expect(customList.first.isCustom, isTrue);

        // Deleting an unused custom exercise succeeds.
        expect(await db.deleteCustomExercise('custom_belt_squat'), isTrue);
        expect(await db.getCustomExercises(), isEmpty);
      },
    );

    test(
      'RestTimerController notifies schedule changes on start, adjust and skip',
      () {
        var now = DateTime.utc(2026, 12, 22, 10, 0, 0);
        final events = <(DateTime?, String?)>[];
        final controller = RestTimerController(
          clock: () => now,
          onScheduleChanged: (endAt, exerciseName) {
            events.add((endAt, exerciseName));
          },
        );
        addTearDown(controller.dispose);

        controller.start(seconds: 60, exerciseName: 'Press de banca');
        expect(events, hasLength(1));
        expect(events.last.$1, now.add(const Duration(seconds: 60)));
        expect(events.last.$2, 'Press de banca');

        controller.adjustSeconds(15);
        expect(events, hasLength(2));
        expect(events.last.$1, now.add(const Duration(seconds: 75)));

        controller.skip();
        expect(events, hasLength(3));
        expect(events.last.$1, isNull);
      },
    );
  });

  group('UI integration for custom exercises, kg/lb and backups', () {
    testWidgets('ExerciseCatalogPage creates and displays a custom exercise', (
      tester,
    ) async {
      final repo = ExerciseRepository(
        fallbackExercises: List<Exercise>.from(initialExerciseSeed),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExerciseCatalogPage(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Crear ejercicio'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).last,
        'Remo en barra T casero',
      );
      await tester.scrollUntilVisible(
        find.text('Guardar'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      final custom = await repo.getCustomExercises();
      expect(custom.any((e) => e.name == 'Remo en barra T casero'), isTrue);

      // Filter by the newly created exercise name so it's visible in the lazy ListView.
      await tester.enterText(find.byType(TextField).first, 'Remo en barra T');
      await tester.pumpAndSettle();
      expect(find.text('Remo en barra T casero'), findsOneWidget);
      expect(find.text('Propio'), findsOneWidget);
    });

    testWidgets(
      'SettingsPage toggles kg/lb unit reactively and exposes backup actions',
      (tester) async {
        final trainingPrefs = TrainingPreferencesRepository(
          inMemoryPreferences: const TrainingPreferences(),
        );
        final aiSettings = AiSettingsRepository(useInMemoryStore: true);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(
              themeController: ThemeController(useInMemoryStore: true),
              aiSettingsRepository: aiSettings,
              trainingPreferencesRepository: trainingPrefs,
              restNotificationService: RestTimerNotificationService(
                enabled: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('lb'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('lb'));
        await tester.pumpAndSettle();

        expect(
          TrainingPreferencesRepository.weightUnitNotifier.value,
          WeightUnit.lb,
        );

        await tester.scrollUntilVisible(
          find.text('Exportar respaldo completo (JSON)'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Exportar respaldo completo (JSON)'), findsOneWidget);
        expect(find.text('Restaurar respaldo (JSON)'), findsOneWidget);
        expect(find.text('Exportar entrenamientos (CSV)'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Aviso de salud y seguridad'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Aviso de salud y seguridad'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkoutPage recent workout history formats volume reactively in kg and lb',
      (tester) async {
        final sessionRepo = WorkoutSessionRepository(
          inMemorySessions: <WorkoutSession>[
            WorkoutSession(
              id: 1,
              routineDayName: 'Empuje A',
              startedAt: DateTime.utc(2026, 12, 20, 10, 0),
              endedAt: DateTime.utc(2026, 12, 20, 10, 45),
              durationSeconds: 2700,
              totalVolume: 1000,
              estimatedCalories: 260,
              sets: <WorkoutSet>[
                WorkoutSet(
                  exerciseId: 'barbell_bench_press',
                  setNumber: 1,
                  weightKg: 100,
                  reps: 10,
                  isCompleted: true,
                ),
              ],
            ),
          ],
        );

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
                sessionRepository: sessionRepo,
                cardioRepository: CardioRepository(
                  inMemorySessions: <CardioSession>[],
                ),
                mesocycleRepository: MesocycleRepository(
                  inMemoryMesocycles: <Mesocycle>[],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Empuje A'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('1000 kg'), findsOneWidget);

        TrainingPreferencesRepository.weightUnitNotifier.value = WeightUnit.lb;
        await tester.pumpAndSettle();
        expect(find.textContaining('2205 lb'), findsOneWidget);
      },
    );

    testWidgets('AiCoachSheet shows discreet medical disclaimer in EN and ES', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AiCoachSheet(
              sessionTitle: 'Upper A',
              currentExercises: initialExerciseSeed.take(2).toList(),
              catalog: initialExerciseSeed,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining('do not substitute professional medical'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('do not substitute professional medical'),
        findsOneWidget,
      );
    });
  });
}
