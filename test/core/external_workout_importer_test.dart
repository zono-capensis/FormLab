import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/backup/external_workout_importer.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/preferences/training_preferences_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/core/units/weight_unit_formatter.dart';
import 'package:formlab/features/settings/presentation/settings_page.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/rest_timer_notification_service.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _sampleHevyCsv = '''
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Upper A",10 Dec 2026, 09:00,"10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,"Pause at bottom",2,dropset,60,10,,,9
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,,0,warmup,40,8,,,
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,,1,normal,80,8,,,8.5
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Zercher Sandbag Carry",1,,0,failure,50,6,,,10
"Lower B","12 Dec 2026, 18:00","12 Dec 2026, 18:45","","Squat (Barbell)",,,0,normal,100,5,,,8
''';

// Valid RFC-4180 Hevy CSV (all comma-containing dates properly quoted).
const String _validHevyCsv = '''
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,"Pause at bottom",2,dropset,60,10,,,9
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,,0,warmup,40,8,,,
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Bench Press (Barbell)",,,1,normal,80,8,,,8.5
"Upper A","10 Dec 2026, 09:00","10 Dec 2026, 09:50","Solid session, high energy","Zercher Sandbag Carry",1,,0,failure,50,6,,,10
"Lower B","12 Dec 2026, 18:00","12 Dec 2026, 18:45","","Squat (Barbell)",,,0,normal,100,5,,,8
''';

const String _sampleStrongCsv = '''
Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE
2026-12-14 07:30:00,Push Day,1h 15m,Bench Press (Barbell),W,135,8,0,0,Warmup,Great morning,
2026-12-14 07:30:00,Push Day,1h 15m,Bench Press (Barbell),1,225,5,0,0,,Great morning,8.5
2026-12-14 07:30:00,Push Day,1h 15m,Bench Press (Barbell),D,185,8,0,0,,Great morning,9.5
2026-12-14 07:30:00,Push Day,1h 15m,Bench Press (Barbell),Rest Timer,0,0,0,90,,,
2026-12-14 07:30:00,Push Day,1h 15m,Cable Tricep Mystery Press,F,70,12,0,0,,Great morning,10
2026-12-16 08:00:00,Pull Day,45m,Lat Pulldown (Cable),1,150,10,0,0,,,8
''';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('ExternalWorkoutImporter (Hevy & Strong CSV)', () {
    test('auto-detects Hevy CSV, groups sessions, sorts sets, creates custom exercises and prevents duplicates', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final importer = ExternalWorkoutImporter(database: db);
      final catalog = await db.getExercises();

      final preview = ExternalWorkoutImporter.parseCsvContent(
        _validHevyCsv,
        catalog: catalog,
      );
      expect(preview, isNotNull);
      expect(preview!.source, ExternalWorkoutSource.hevy);
      expect(preview.detectedWeightUnit, WeightUnit.kg);
      expect(preview.unitDetectedFromHeader, isTrue);
      expect(preview.sessions, hasLength(2));
      expect(preview.totalSets, 5);
      expect(preview.matchedExercisesCount, 2);
      expect(preview.newCustomExercisesCount, 1);

      // Verify sets inside "Upper A" are sorted by set_index (0 warmup -> 1 normal -> 2 dropset).
      final upperA = preview.sessions.firstWhere(
        (s) => s.workoutTitle == 'Upper A',
      );
      expect(upperA.durationSeconds, 3000); // 50 minutes
      expect(upperA.notes, 'Solid session, high energy');
      expect(upperA.sets, hasLength(4));
      expect(upperA.sets[0].setType, WorkoutSetType.warmup);
      expect(upperA.sets[1].setType, WorkoutSetType.normal);
      expect(upperA.sets[2].setType, WorkoutSetType.dropset);
      expect(upperA.sets[3].setType, WorkoutSetType.failure);
      expect(upperA.sets[3].supersetGroupId, '1');

      final mappings = <String, ExternalExerciseMapping>{
        for (final m in preview.exerciseMappings) m.sourceName: m,
      };
      expect(
        mappings['Bench Press (Barbell)']!.matchedExercise!.id,
        'barbell_bench_press',
      );
      expect(
        mappings['Squat (Barbell)']!.matchedExercise!.id,
        'barbell_back_squat',
      );
      expect(mappings['Zercher Sandbag Carry']!.createAsCustom, isTrue);

      // First import commits cleanly.
      final firstResult = await importer.commitImport(
        preview: preview,
        mappingsBySourceName: mappings,
        weightUnit: WeightUnit.kg,
      );
      expect(firstResult.sessionsImported, 2);
      expect(firstResult.sessionsSkippedDuplicates, 0);
      expect(firstResult.setsImported, 5);
      expect(firstResult.customExercisesCreated, 1);

      final savedSessions = await db.getRecentWorkoutSessions();
      expect(savedSessions, hasLength(2));
      final savedUpper = savedSessions.firstWhere(
        (s) => s.routineDayName == 'Upper A',
      );
      // Warmup (40*8) excluded from effective volume: 80*8 + 60*10 + 50*6 = 1540 kg.
      expect(savedUpper.totalVolume, 1540.0);

      final customExercises = await db.getCustomExercises();
      expect(customExercises, hasLength(1));
      expect(customExercises.first.name, 'Zercher Sandbag Carry');

      // Re-importing the exact same file skips all duplicate sessions.
      final secondResult = await importer.commitImport(
        preview: preview,
        mappingsBySourceName: mappings,
        weightUnit: WeightUnit.kg,
      );
      expect(secondResult.sessionsImported, 0);
      expect(secondResult.sessionsSkippedDuplicates, 2);
      expect(secondResult.customExercisesCreated, 0);
      expect(await db.getRecentWorkoutSessions(), hasLength(2));
    });

    test('auto-detects Strong CSV, converts lb to kg, ignores Rest Timer rows, supports manual exercise linking and prevents duplicates', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final importer = ExternalWorkoutImporter(database: db);
      final catalog = await db.getExercises();

      final preview = ExternalWorkoutImporter.parseCsvContent(
        _sampleStrongCsv,
        catalog: catalog,
        defaultWeightUnit: WeightUnit.lb,
      );
      expect(preview, isNotNull);
      expect(preview!.source, ExternalWorkoutSource.strong);
      expect(preview.unitDetectedFromHeader, isFalse);
      expect(preview.sessions, hasLength(2));
      // 5 valid sets (Rest Timer row ignored).
      expect(preview.totalSets, 5);

      final pushDay = preview.sessions.firstWhere(
        (s) => s.workoutTitle == 'Push Day',
      );
      expect(pushDay.durationSeconds, 4500); // 1h 15m
      expect(pushDay.sets, hasLength(4));
      expect(pushDay.sets[0].setType, WorkoutSetType.warmup);
      expect(pushDay.sets[1].setType, WorkoutSetType.normal);
      expect(pushDay.sets[2].setType, WorkoutSetType.dropset);
      expect(pushDay.sets[3].setType, WorkoutSetType.failure);

      // Manually link unmatched "Cable Tricep Mystery Press" to existing triceps pushdown.
      final tricepsEx = catalog.firstWhere(
        (e) => e.id == 'cable_rope_triceps_pushdown',
      );
      final mappings = <String, ExternalExerciseMapping>{
        for (final m in preview.exerciseMappings) m.sourceName: m,
      };
      mappings['Cable Tricep Mystery Press'] =
          mappings['Cable Tricep Mystery Press']!.linkTo(tricepsEx);

      final result = await importer.commitImport(
        preview: preview,
        mappingsBySourceName: mappings,
        weightUnit: WeightUnit.lb,
      );
      expect(result.sessionsImported, 2);
      expect(result.customExercisesCreated, 0);

      final savedSessions = await db.getRecentWorkoutSessions();
      final savedPush = savedSessions.firstWhere(
        (s) => s.routineDayName == 'Push Day',
      );
      // 225 lb converted internally to ~102.06 kg.
      final workingBench = savedPush.sets.firstWhere(
        (s) =>
            s.exerciseId == 'barbell_bench_press' &&
            s.setType == WorkoutSetType.normal,
      );
      expect(workingBench.weightKg, closeTo(102.06, 0.05));
      expect(
        savedPush.sets.any(
          (s) => s.exerciseId == 'cable_rope_triceps_pushdown',
        ),
        isTrue,
      );

      // Duplicate import is safely skipped.
      final retry = await importer.commitImport(
        preview: preview,
        mappingsBySourceName: mappings,
        weightUnit: WeightUnit.lb,
      );
      expect(retry.sessionsImported, 0);
      expect(retry.sessionsSkippedDuplicates, 2);
    });

    test('rolls back custom exercises and sessions atomically if SQLite fails mid-import', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final importer = ExternalWorkoutImporter(database: db);
      final catalog = await db.getExercises();
      final preview = ExternalWorkoutImporter.parseCsvContent(
        _validHevyCsv,
        catalog: catalog,
      )!;
      final mappings = <String, ExternalExerciseMapping>{
        for (final m in preview.exerciseMappings) m.sourceName: m,
      };

      // Trigger a SQLite error when inserting workout sets.
      final rawDb = await db.database;
      await rawDb.execute('''
          CREATE TRIGGER fail_imported_sets
          BEFORE INSERT ON workout_sets
          BEGIN
            SELECT RAISE(ABORT, 'simulated csv import failure');
          END;
        ''');

      await expectLater(
        importer.commitImport(
          preview: preview,
          mappingsBySourceName: mappings,
          weightUnit: WeightUnit.kg,
        ),
        throwsA(isA<DatabaseException>()),
      );

      // Neither custom exercises nor sessions should have been committed.
      expect(await db.getCustomExercises(), isEmpty);
      expect(await db.getRecentWorkoutSessions(), isEmpty);
    });

    test('returns null cleanly for invalid or unrecognized CSV content', () {
      expect(
        ExternalWorkoutImporter.parseCsvContent(
          'foo,bar\n1,2',
          catalog: initialExerciseSeed,
        ),
        isNull,
      );
      expect(
        ExternalWorkoutImporter.parseCsvContent(
          '',
          catalog: initialExerciseSeed,
        ),
        isNull,
      );
      // Malformed unquoted Hevy date still safely ignores broken rows without crashing.
      final partial = ExternalWorkoutImporter.parseCsvContent(
        _sampleHevyCsv,
        catalog: initialExerciseSeed,
      );
      expect(partial, isNotNull);
      expect(partial!.sessions, hasLength(2));
    });
  });

  group('SettingsPage Hevy/Strong CSV UI integration', () {
    testWidgets(
      'opens preview sheet from Settings Data & Backups and imports sessions',
      (tester) async {
        final db = AppDatabase.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        );
        addTearDown(db.close);

        final importer = ExternalWorkoutImporter(
          database: db,
          csvFileContentPicker: () async => _validHevyCsv,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsPage(
              themeController: ThemeController(useInMemoryStore: true),
              aiSettingsRepository: AiSettingsRepository(
                useInMemoryStore: true,
              ),
              trainingPreferencesRepository: TrainingPreferencesRepository(
                inMemoryPreferences: const TrainingPreferences(),
              ),
              externalWorkoutImporter: importer,
              exerciseRepository: ExerciseRepository(
                database: db,
                fallbackExercises: initialExerciseSeed,
              ),
              restNotificationService: RestTimerNotificationService(
                enabled: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final mainScroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Importar desde Hevy / Strong (CSV)'),
          250,
          scrollable: mainScroll,
        );
        await tester.ensureVisible(
          find.text('Importar desde Hevy / Strong (CSV)'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Importar desde Hevy / Strong (CSV)'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Vista previa de importación'), findsOneWidget);
        expect(find.text('Origen detectado: Hevy'), findsOneWidget);
        expect(find.text('2 sesiones'), findsOneWidget);
        expect(find.text('Zercher Sandbag Carry'), findsOneWidget);

        await tester.tap(find.text('Importar 2 sesiones'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Historial importado: 2 sesiones'),
          findsOneWidget,
        );
        final imported = await tester.runAsync(
          () => db.getRecentWorkoutSessions(),
        );
        expect(imported, hasLength(2));
      },
    );
  });
}
