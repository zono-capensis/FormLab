import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/ecosystem/ecosystem_sync_service.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:formlab/features/mobility/data/mobility_repository.dart';
import 'package:formlab/features/mobility/data/mobility_seed.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/settings/presentation/settings_page.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('EcosystemSyncService', () {
    test('builds valid Macrolab daily JSON export aggregating strength, cardio and readiness', () async {
      final service = EcosystemSyncService(inMemoryHealthConnectEnabled: false);
      final today = DateTime(2026, 12, 18, 12, 0);

      final export = await service.buildDailyExport(
        date: today,
        overrideWorkouts: <WorkoutSession>[
          WorkoutSession(
            routineDayName: 'Torso A',
            startedAt: DateTime(2026, 12, 18, 8, 0),
            endedAt: DateTime(2026, 12, 18, 8, 45),
            durationSeconds: 2700,
            totalVolume: 3250.5,
            estimatedCalories: 280,
          ),
        ],
        overrideCardio: <CardioSession>[
          CardioSession(
            type: CardioType.treadmill,
            durationMinutes: 20,
            estimatedCalories: 150,
            createdAt: DateTime(2026, 12, 18, 9, 0),
          ),
        ],
        overrideMobility: <MobilityLog>[
          MobilityLog(
            routineId: 'desk_neck_traps',
            durationSeconds: 300,
            completedAt: DateTime(2026, 12, 18, 15, 0),
          ),
        ],
        overrideCheckin: DailyCheckin(
          checkinDate: '2026-12-18',
          readinessScore: 88,
          readinessStatus: ReadinessLevel.optimal,
          createdAt: DateTime(2026, 12, 18, 7, 0),
          updatedAt: DateTime(2026, 12, 18, 7, 0),
        ),
      );

      final decoded = jsonDecode(export.toPrettyJson()) as Map<String, dynamic>;
      expect(decoded['fecha'], '2026-12-18');
      expect(decoded['tipoEntreno'], 'fuerza_y_cardio');
      expect(decoded['duracionMinutos'], 70);
      expect(decoded['volumenKg'], 3250.5);
      expect(decoded['caloriasEstimadas'], 430);
      expect(decoded['readinessScore'], 88);
    });

    test('builds ChefLab Deep Link and returns fallback prompt when app is not installed', () async {
      Uri? attemptedUri;
      final service = EcosystemSyncService(
        uriLauncher: (uri) async {
          attemptedUri = uri;
          return false;
        },
        inMemoryHealthConnectEnabled: false,
      );

      final result = await service.openChefLabPostWorkout(
        caloriesBurned: 350,
        workoutType: 'fuerza',
      );

      expect(result.launched, isFalse);
      expect(attemptedUri?.scheme, 'cheflab');
      expect(attemptedUri?.host, 'recipes');
      expect(attemptedUri?.queryParameters['filter'], 'high_protein');
      expect(attemptedUri?.queryParameters['post_workout'], 'true');
      expect(attemptedUri?.queryParameters['kcal_burned'], '350');
      expect(
        result.fallbackPrompt,
        'Receta alta en proteína para post-entreno (~350 kcal quemadas)',
      );
    });
  });

  testWidgets(
    'SettingsPage toggles Health Connect, exports Macrolab JSON and handles ChefLab fallback',
    (tester) async {
      final ecosystem = EcosystemSyncService(
        uriLauncher: (_) async => false,
        inMemoryHealthConnectEnabled: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(
            themeController: ThemeController(),
            aiSettingsRepository: AiSettingsRepository(useInMemoryStore: true),
            mobilityRepository: MobilityRepository(
              fallbackRoutines: initialMobilitySeed,
              inMemoryLogs: const <MobilityLog>[],
              inMemoryReminder: const MobilityReminderConfig(
                enabled: false,
                hour: 16,
                minute: 0,
              ),
            ),
            ecosystemService: ecosystem,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to Ecosystem section and ensure button is visible on screen.
      await tester.scrollUntilVisible(
        find.text('Exportar resumen de hoy (JSON)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Exportar resumen de hoy (JSON)'));
      await tester.pumpAndSettle();
      expect(find.text('Preparación Health Connect'), findsOneWidget);

      // Open JSON export modal for Macrolab.
      await tester.tap(find.text('Exportar resumen de hoy (JSON)'));
      await tester.pumpAndSettle();
      expect(find.text('Resumen de hoy (Macrolab)'), findsOneWidget);
      expect(find.text('Copiar JSON'), findsOneWidget);

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();

      // Tap ChefLab Deep Link button and verify fallback SnackBar with Copy Prompt action.
      await tester.scrollUntilVisible(
        find.text('Buscar comida post-entreno en ChefLab'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.text('Buscar comida post-entreno en ChefLab'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buscar comida post-entreno en ChefLab'));
      await tester.pumpAndSettle();

      expect(find.text('Copiar prompt'), findsOneWidget);
    },
  );
}
