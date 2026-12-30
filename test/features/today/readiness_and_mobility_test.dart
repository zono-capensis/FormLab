import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/mobility/data/mobility_repository.dart';
import 'package:formlab/features/mobility/data/mobility_seed.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/mobility/presentation/mobility_page.dart';
import 'package:formlab/features/mobility/presentation/mobility_player_screen.dart';
import 'package:formlab/features/today/data/daily_checkin_repository.dart';
import 'package:formlab/features/today/domain/readiness_calculator_service.dart';
import 'package:formlab/features/today/presentation/today_page.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const calculator = ReadinessCalculatorService();

  group('ReadinessCalculatorService', () {
    test(
      'classifies optimal (green), moderate (yellow) and low (red) scores',
      () {
        final green = calculator.calculate(
          sleepHours: 8.0,
          sleepQuality: 5,
          energyLevel: 5,
          stressLevel: 1,
        );
        expect(green.score, 100);
        expect(green.level, ReadinessLevel.optimal);

        final yellow = calculator.calculate(
          sleepHours: 6.5,
          sleepQuality: 3,
          energyLevel: 3,
          stressLevel: 3,
        );
        expect(yellow.score, inInclusiveRange(50, 74));
        expect(yellow.level, ReadinessLevel.moderate);

        final red = calculator.calculate(
          sleepHours: 4.5,
          sleepQuality: 1,
          energyLevel: 1,
          stressLevel: 5,
          soreMuscles: const <String>['Zona lumbar', 'Cuádriceps'],
        );
        expect(red.score, lessThan(50));
        expect(red.level, ReadinessLevel.low);
      },
    );

    test('recommends targeted mobility routine based on sore muscles', () {
      expect(
        calculator.recommendedMobilityRoutineId(
          soreMuscles: const <String>['Zona lumbar'],
        ),
        'lumbar_decompression',
      );
      expect(
        calculator.recommendedMobilityRoutineId(
          soreMuscles: const <String>['Brazos / Muñecas'],
        ),
        'wrists_forearms_care',
      );
    });
  });

  testWidgets(
    'TodayPage completes morning check-in and updates readiness traffic light',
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
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pendiente'), findsOneWidget);

      // Open check-in modal and save default optimal values (7.5h, 4/5, 4/5, stress 2/5).
      await tester.ensureVisible(find.text('Registrar check-in diario'));
      await tester.tap(find.text('Registrar check-in diario'));
      await tester.pumpAndSettle();

      expect(find.text('Horas de sueño'), findsOneWidget);
      await tester.tap(find.text('Guardar check-in'));
      await tester.pumpAndSettle();

      expect(find.text('Completado'), findsOneWidget);
      final saved = await checkinRepo.getTodayCheckin();
      expect(saved, isNotNull);
      expect(saved!.readinessScore, greaterThanOrEqualTo(75));
      expect(saved.readinessStatus, ReadinessLevel.optimal);
    },
  );

  testWidgets(
    'MobilityPage filters routines and MobilityPlayerScreen logs completion',
    (tester) async {
      final mobilityRepo = MobilityRepository(
        fallbackRoutines: initialMobilitySeed,
        inMemoryLogs: <MobilityLog>[],
        inMemoryReminder: const MobilityReminderConfig(
          enabled: false,
          hour: 16,
          minute: 0,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: MobilityPage(repository: mobilityRepo)),
        ),
      );
      await tester.pumpAndSettle();

      // Filter by category "Muñecas".
      await tester.tap(find.widgetWithText(FilterChip, 'Muñecas'));
      await tester.pumpAndSettle();
      expect(find.text('Salud de muñecas y antebrazos'), findsOneWidget);
      expect(find.text('Movilidad de cadera y flexores'), findsNothing);

      // Toggle daily reminder switch.
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect((await mobilityRepo.getReminderConfig()).enabled, isTrue);

      // Launch MobilityPlayerScreen directly with a 2-step routine to test controls and completion log.
      const shortRoutine = MobilityRoutine(
        id: 'desk_neck_traps',
        name: 'Pausa rápida',
        category: MobilityCategory.neckBack,
        estimatedMinutes: 2,
        description: 'Prueba',
        steps: <MobilityStep>[
          MobilityStep(
            routineId: 'desk_neck_traps',
            orderIndex: 0,
            title: 'Paso 1',
            instruction: 'Respira y relaja hombros.',
            durationSeconds: 30,
            sideAware: true,
          ),
          MobilityStep(
            routineId: 'desk_neck_traps',
            orderIndex: 1,
            title: 'Paso 2',
            instruction: 'Círculos suaves.',
            durationSeconds: 30,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MobilityPlayerScreen(
            routine: shortRoutine,
            repository: mobilityRepo,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Paso 1'), findsOneWidget);
      expect(find.text('00:30'), findsOneWidget);

      // Add +15s and pause/resume.
      await tester.tap(find.text('+15s'));
      await tester.pump();
      expect(find.text('00:45'), findsOneWidget);

      await tester.tap(find.text('Pausa'));
      await tester.pump();
      expect(find.text('Reanudar'), findsOneWidget);

      // Advance to step 2 and finish.
      await tester.tap(find.byTooltip('Siguiente'));
      await tester.pump();
      expect(find.text('Paso 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Finalizar'));
      await tester.pumpAndSettle();
      expect(find.text('¡Pausa completada!'), findsOneWidget);

      final logs = await mobilityRepo.getRecentLogs();
      expect(logs, hasLength(1));
      expect(logs.first.routineId, 'desk_neck_traps');
    },
  );
}
