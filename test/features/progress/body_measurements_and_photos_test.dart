import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/preferences/training_preferences_repository.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/units/weight_unit_formatter.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/progress/data/body_tracking_repository.dart';
import 'package:formlab/features/progress/data/progress_repository.dart';
import 'package:formlab/features/progress/domain/body_measurement.dart';
import 'package:formlab/features/progress/presentation/progress_page.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// 1x1 transparent PNG bytes so Image.file renders cleanly in widget tests.
const List<int> _tinyPngBytes = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  tearDown(() {
    TrainingPreferencesRepository.weightUnitNotifier.value = WeightUnit.kg;
  });

  group('BodyTrackingRepository privacy & SQLite persistence', () {
    test('copies picked photo into private internal directory with .nomedia and deletes both DB row and physical file', () async {
      final tempRoot = await Directory.systemTemp.createTemp(
        'formlab_body_track_',
      );
      addTearDown(() => tempRoot.delete(recursive: true));

      final sourceDir = Directory(p.join(tempRoot.path, 'picked_source'))
        ..createSync(recursive: true);
      final appDocsDir = Directory(p.join(tempRoot.path, 'app_private_docs'))
        ..createSync(recursive: true);

      final pickedFile = File(p.join(sourceDir.path, 'camera_shot.png'))
        ..writeAsBytesSync(_tinyPngBytes);

      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final repo = BodyTrackingRepository(
        database: db,
        documentsDirectoryProvider: () async => appDocsDir,
      );

      final savedPhoto = await repo.importPrivatePhoto(
        sourceImagePath: pickedFile.path,
        angle: ProgressPhotoAngle.front,
        recordedAt: DateTime.utc(2026, 12, 20, 9, 0),
      );

      expect(savedPhoto.id, isNotNull);
      expect(savedPhoto.localPath, startsWith(appDocsDir.path));
      expect(
        savedPhoto.localPath,
        contains(BodyTrackingRepository.privatePhotosFolderName),
      );
      expect(File(savedPhoto.localPath).existsSync(), isTrue);
      expect(
        File(
          p.join(
            appDocsDir.path,
            BodyTrackingRepository.privatePhotosFolderName,
            '.nomedia',
          ),
        ).existsSync(),
        isTrue,
      );

      final loaded = await repo.getPhotos(angle: ProgressPhotoAngle.front);
      expect(loaded, hasLength(1));

      await repo.deletePhoto(savedPhoto);
      expect(await repo.getPhotos(), isEmpty);
      expect(File(savedPhoto.localPath).existsSync(), isFalse);
    });
  });

  group('ProgressPage BodyTrackingSection UI', () {
    testWidgets(
      'logs measurements respecting kg/lb unit and supports private side-by-side photo comparison & deletion',
      (tester) async {
        final tempRoot = Directory.systemTemp.createTempSync(
          'formlab_body_ui_',
        );
        addTearDown(() {
          if (tempRoot.existsSync()) {
            tempRoot.deleteSync(recursive: true);
          }
        });
        final appDocsDir = Directory(p.join(tempRoot.path, 'docs'))
          ..createSync(recursive: true);
        final sourcePhoto = File(p.join(tempRoot.path, 'sample.png'))
          ..writeAsBytesSync(_tinyPngBytes);

        final photo1 = File(p.join(appDocsDir.path, 'front_old.png'))
          ..writeAsBytesSync(_tinyPngBytes);

        final trackingRepo = BodyTrackingRepository(
          documentsDirectoryProvider: () async => appDocsDir,
          inMemoryMeasurements: <BodyMeasurement>[
            BodyMeasurement(
              id: 1,
              recordedAt: DateTime.utc(2026, 12, 10, 8, 0),
              weightKg: 80.0,
              waistCm: 84.0,
            ),
          ],
          inMemoryPhotos: <ProgressPhoto>[
            ProgressPhoto(
              id: 10,
              recordedAt: DateTime.utc(2026, 12, 1, 8, 0),
              angle: ProgressPhotoAngle.front,
              localPath: photo1.path,
            ),
          ],
        );

        TrainingPreferencesRepository.weightUnitNotifier.value = WeightUnit.lb;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ProgressPage(
                repository: ProgressRepository(
                  inMemoryWorkouts: const <WorkoutSession>[],
                  inMemoryCardio: const <CardioSession>[],
                  inMemoryCheckins: const <DailyCheckin>[],
                  inMemoryMobilityLogs: const <MobilityLog>[],
                  inMemoryCatalog: initialExerciseSeed,
                ),
                userProfileRepository: UserProfileRepository(
                  inMemoryProfile: const UserBodyProfile(),
                ),
                bodyTrackingRepository: trackingRepo,
                photoPathPicker: (_) async => sourcePhoto.path,
                now: DateTime.utc(2026, 12, 30, 9, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final mainScroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Medidas y progreso corporal'),
          300,
          scrollable: mainScroll,
        );
        expect(find.text('Medidas y progreso corporal'), findsOneWidget);

        // Weight (80 kg) renders formatted in active `lb` unit (176.5 lb).
        await tester.scrollUntilVisible(
          find.text('Peso: 176.5 lb'),
          250,
          scrollable: mainScroll,
        );
        expect(find.text('Peso: 176.5 lb'), findsOneWidget);

        // Open quick measurement form and save a new entry in lb.
        await tester.scrollUntilVisible(
          find.text('Registrar medidas'),
          -250,
          scrollable: mainScroll,
        );
        await tester.ensureVisible(find.text('Registrar medidas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Registrar medidas'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, '172');
        await tester.scrollUntilVisible(
          find.text('Guardar'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        final savedMeasurements = await trackingRepo.getMeasurements();
        expect(savedMeasurements, hasLength(2));
        expect(savedMeasurements.first.weightKg, closeTo(78.02, 0.1));

        // Switch to Private Photos sub-view.
        await tester.ensureVisible(find.text('Fotos privadas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fotos privadas'));
        await tester.pumpAndSettle();
        expect(find.textContaining('carpeta privada interna'), findsOneWidget);

        // Ensure Gallery button is clearly visible above any SnackBar before tapping.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Galería'),
          150,
          scrollable: mainScroll,
        );
        await tester.tap(find.text('Galería'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pumpAndSettle();

        expect(await trackingRepo.getPhotos(), hasLength(2));

        await tester.scrollUntilVisible(
          find.text('Comparación lado a lado'),
          200,
          scrollable: mainScroll,
        );
        expect(find.text('Comparación lado a lado'), findsOneWidget);
        expect(find.text('Fotos guardadas (2)'), findsOneWidget);

        // Delete the first listed photo and verify physical file + record removal.
        final photosBeforeDelete = await trackingRepo.getPhotos();
        final newestPath = photosBeforeDelete.first.localPath;
        expect(File(newestPath).existsSync(), isTrue);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byIcon(Icons.delete_outline_rounded).first,
          200,
          scrollable: mainScroll,
        );
        await tester.ensureVisible(
          find.byIcon(Icons.delete_outline_rounded).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();

        expect(await trackingRepo.getPhotos(), hasLength(1));
        expect(File(newestPath).existsSync(), isFalse);
      },
    );
  });
}
