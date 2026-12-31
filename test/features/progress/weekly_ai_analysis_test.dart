import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/core/ai/weekly_analysis_cache_repository.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/core/units/weight_unit_formatter.dart';
import 'package:formlab/features/mobility/domain/mobility_routine.dart';
import 'package:formlab/features/progress/data/body_tracking_repository.dart';
import 'package:formlab/features/progress/data/progress_repository.dart';
import 'package:formlab/features/progress/domain/body_measurement.dart';
import 'package:formlab/features/progress/domain/weekly_training_summary.dart';
import 'package:formlab/features/progress/presentation/progress_page.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/mesocycle.dart';
import 'package:formlab/features/workout/domain/progression_engine_service.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final referenceNow = DateTime(2026, 12, 30, 18, 0);

  group('WeeklyTrainingSummaryBuilder', () {
    const builder = WeeklyTrainingSummaryBuilder();

    test('handles weeks with zero workouts and zero check-ins safely', () {
      final summary = builder.build(
        workoutSessions: const <WorkoutSession>[],
        cardioSessions: const <CardioSession>[],
        checkins: const <DailyCheckin>[],
        mobilityLogs: const <MobilityLog>[],
        catalog: initialExerciseSeed,
        weightUnit: WeightUnit.kg,
        languageCode: 'es',
        now: referenceNow,
      );

      expect(summary.hasWorkouts, isFalse);
      expect(summary.completedSessions, 0);
      expect(summary.plannedSessions, isNull);
      expect(summary.totalDurationMinutes, 0);
      expect(summary.totalVolumeKg, 0);
      expect(summary.totalVolumeFormatted, '0 kg');
      expect(summary.muscleDistribution, isEmpty);
      expect(summary.personalRecords, isEmpty);
      expect(summary.stalledExercises, isEmpty);
      expect(summary.recovery.checkinsCount, 0);
      expect(summary.recovery.averageReadinessScore, isNull);
      expect(summary.recovery.averageRecoveryPercent, 100);

      final decoded =
          jsonDecode(summary.toPrettyJson()) as Map<String, dynamic>;
      expect(decoded['adherence'], isA<Map<String, dynamic>>());
      expect(decoded['volume'], isA<Map<String, dynamic>>());
      expect(decoded['recovery'], isA<Map<String, dynamic>>());
    });

    test('computes volume in kg/lb, PRs, ProgressionEngine stalls, recovery, and omits all sensitive personal data', () {
      final olderSession = WorkoutSession(
        id: 1,
        routineDayName: 'Upper A',
        startedAt: referenceNow.subtract(const Duration(days: 12, hours: 1)),
        endedAt: referenceNow.subtract(const Duration(days: 12)),
        durationSeconds: 3000,
        totalVolume: 2000,
        estimatedCalories: 300,
        notes: 'CONFIDENTIAL_NOTE user@example.com John Doe AIzaSecret123',
        sets: const <WorkoutSet>[
          // Bench press prior baseline: 80kg x 8 (e1RM ~101.3kg)
          WorkoutSet(
            sessionId: 1,
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 80,
            reps: 8,
            rir: 2,
            isCompleted: true,
          ),
          // Overhead press prior failed session (< targetRepMin 8)
          WorkoutSet(
            sessionId: 1,
            exerciseId: 'barbell_overhead_press',
            setNumber: 1,
            weightKg: 50,
            reps: 6,
            rir: 0,
            isCompleted: true,
          ),
        ],
      );

      final weeklySession1 = WorkoutSession(
        id: 2,
        routineDayName: 'Upper A',
        startedAt: referenceNow.subtract(const Duration(days: 4, hours: 1)),
        endedAt: referenceNow.subtract(const Duration(days: 4)),
        durationSeconds: 3600,
        totalVolume: 2450,
        estimatedCalories: 360,
        notes: 'PRIVATE_PHOTO=/data/user/0/app/private_progress_photos/p1.jpg',
        sets: const <WorkoutSet>[
          // Warmup must be ignored in PRs and stalls
          WorkoutSet(
            sessionId: 2,
            exerciseId: 'barbell_bench_press',
            setNumber: 1,
            weightKg: 40,
            reps: 10,
            setType: WorkoutSetType.warmup,
            isCompleted: true,
          ),
          // Bench PR: 85kg x 9 (e1RM ~110.5kg > 101.3kg)
          WorkoutSet(
            sessionId: 2,
            exerciseId: 'barbell_bench_press',
            setNumber: 2,
            weightKg: 85,
            reps: 9,
            rir: 2,
            isCompleted: true,
          ),
          // Overhead press second consecutive failed session (< targetRepMin 8)
          WorkoutSet(
            sessionId: 2,
            exerciseId: 'barbell_overhead_press',
            setNumber: 1,
            weightKg: 50,
            reps: 6,
            rir: 0,
            isCompleted: true,
          ),
        ],
      );

      final weeklySession2 = WorkoutSession(
        id: 3,
        routineDayName: 'Lower A',
        startedAt: referenceNow.subtract(const Duration(days: 1, hours: 1)),
        endedAt: referenceNow.subtract(const Duration(days: 1)),
        durationSeconds: 2700,
        totalVolume: 3000,
        estimatedCalories: 390,
        sets: const <WorkoutSet>[
          WorkoutSet(
            sessionId: 3,
            exerciseId: 'leg_press_45',
            setNumber: 1,
            weightKg: 120,
            reps: 10,
            rir: 1,
            isCompleted: true,
          ),
        ],
      );

      final routine = Routine(
        id: 1,
        name: 'Upper / Lower',
        description: '4d split',
        goal: RoutineGoal.hypertrophy,
        daysPerWeek: 4,
        estimatedMinutes: 60,
        isGenerated: true,
        createdAt: referenceNow.subtract(const Duration(days: 20)),
        days: const <RoutineDay>[
          RoutineDay(
            dayIndex: 1,
            dayName: 'Upper A',
            exercises: <RoutineExercise>[
              RoutineExercise(
                dayIndex: 1,
                dayName: 'Upper A',
                exerciseId: 'barbell_overhead_press',
                orderIndex: 0,
                targetSets: 3,
                targetReps: '8-10',
                targetRepMin: 8,
                targetRepMax: 10,
                restSeconds: 120,
              ),
            ],
          ),
        ],
      );

      final checkins = <DailyCheckin>[
        DailyCheckin(
          checkinDate: DailyCheckin.formatIsoDate(
            referenceNow.subtract(const Duration(days: 1)),
          ),
          sleepHours: 7.5,
          readinessScore: 82,
          readinessStatus: ReadinessLevel.optimal,
          notes: 'SENSITIVE_CHECKIN_NOTE jane.doe@mail.com phone 555-0199',
          createdAt: referenceNow.subtract(const Duration(days: 1)),
          updatedAt: referenceNow.subtract(const Duration(days: 1)),
        ),
        DailyCheckin(
          checkinDate: DailyCheckin.formatIsoDate(referenceNow),
          sleepHours: 6.5,
          readinessScore: 70,
          readinessStatus: ReadinessLevel.moderate,
          soreMuscles: const <String>['Hombros'],
          createdAt: referenceNow,
          updatedAt: referenceNow,
        ),
      ];

      final activeMeso = Mesocycle(
        id: 1,
        name: 'Upper / Lower',
        totalWeeks: 6,
        currentWeek: 3,
        includeDeloadWeek: true,
        startDate: referenceNow.subtract(const Duration(days: 14)),
        isActive: true,
      );

      final summaryLb = builder.build(
        workoutSessions: <WorkoutSession>[
          olderSession,
          weeklySession1,
          weeklySession2,
        ],
        cardioSessions: <CardioSession>[
          CardioSession(
            type: CardioType.walk,
            durationMinutes: 30,
            estimatedCalories: 160,
            createdAt: referenceNow.subtract(const Duration(days: 2)),
          ),
        ],
        checkins: checkins,
        mobilityLogs: <MobilityLog>[
          MobilityLog(
            routineId: 'm1',
            durationSeconds: 720,
            completedAt: referenceNow.subtract(const Duration(days: 1)),
          ),
        ],
        catalog: initialExerciseSeed,
        routines: <Routine>[routine],
        activeMesocycle: activeMeso,
        weightUnit: WeightUnit.lb,
        languageCode: 'en',
        now: referenceNow,
      );

      expect(summaryLb.hasWorkouts, isTrue);
      expect(summaryLb.completedSessions, 2);
      expect(summaryLb.plannedSessions, 4);
      expect(summaryLb.totalDurationMinutes, 105);
      expect(summaryLb.cardioMinutes, 30);
      expect(summaryLb.mobilityMinutes, 12);
      expect(summaryLb.totalVolumeFormatted, endsWith('lb'));
      expect(summaryLb.muscleDistribution, isNotEmpty);

      // Weekly PR detected on Bench Press
      expect(
        summaryLb.personalRecords.any(
          (pr) => pr.exerciseId == 'barbell_bench_press',
        ),
        isTrue,
      );

      // Stalled exercise detected via ProgressionEngineService (miniDeload)
      final ohpStall = summaryLb.stalledExercises
          .where((s) => s.exerciseId == 'barbell_overhead_press')
          .firstOrNull;
      expect(ohpStall, isNotNull);
      expect(ohpStall!.engineAction, ProgressionAction.miniDeload);

      // Recovery averages computed accurately
      expect(summaryLb.recovery.checkinsCount, 2);
      expect(summaryLb.recovery.averageReadinessScore, 76);
      expect(summaryLb.recovery.averageSleepHours, closeTo(7.0, 0.01));

      // Strict privacy verification: zero PII, notes, photos, or keys leak into JSON.
      final serialized = summaryLb.toPrettyJson();
      expect(serialized, isNot(contains('CONFIDENTIAL_NOTE')));
      expect(serialized, isNot(contains('user@example.com')));
      expect(serialized, isNot(contains('John Doe')));
      expect(serialized, isNot(contains('AIzaSecret123')));
      expect(serialized, isNot(contains('PRIVATE_PHOTO')));
      expect(serialized, isNot(contains('private_progress_photos')));
      expect(serialized, isNot(contains('SENSITIVE_CHECKIN_NOTE')));
      expect(serialized, isNot(contains('jane.doe@mail.com')));
    });
  });

  group('GeminiCoachService.generateWeeklyAnalysis', () {
    test(
      'returns missingApiKey when no key is saved without making network calls',
      () async {
        var httpCalls = 0;
        final mockClient = MockClient((request) async {
          httpCalls++;
          return http.Response('{}', 200);
        });
        final service = GeminiCoachService(
          settingsRepository: AiSettingsRepository(useInMemoryStore: true),
          httpClient: mockClient,
        );

        final emptySummary = const WeeklyTrainingSummaryBuilder().build(
          workoutSessions: const <WorkoutSession>[],
          cardioSessions: const <CardioSession>[],
          checkins: const <DailyCheckin>[],
          mobilityLogs: const <MobilityLog>[],
          catalog: initialExerciseSeed,
          now: referenceNow,
        );

        final result = await service.generateWeeklyAnalysis(
          emptySummary,
          locale: 'es',
          now: referenceNow,
        );

        expect(result.success, isFalse);
        expect(result.missingApiKey, isTrue);
        expect(httpCalls, 0);
      },
    );

    test('sends x-goog-api-key header, parses 4 structured blocks, and preserves security', () async {
      String? capturedHeaderKey;
      String? capturedUrl;

      final mockClient = MockClient((request) async {
        capturedHeaderKey = request.headers['x-goog-api-key'];
        capturedUrl = request.url.toString();

        if (request.method == 'GET') {
          return http.Response(
            jsonEncode(<String, Object>{
              'models': <Object>[
                <String, Object>{
                  'name': 'models/gemini-3.5-flash-lite',
                  'displayName': 'Gemini 3.5 Flash Lite',
                  'supportedGenerationMethods': <String>['generateContent'],
                },
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode(<String, Object>{
            'candidates': <Object>[
              <String, Object>{
                'content': <String, Object>{
                  'parts': <Object>[
                    <String, Object>{
                      'thought': true,
                      'text': 'Internal reasoning hidden from user.',
                    },
                    <String, Object>{
                      'text': '''```json
{
  "weekSummary": "Completaste 3 sesiones sólidas y lograste un PR en press de banca.",
  "attentionPoints": "Press militar lleva dos sesiones sin alcanzar las reps mínimas.",
  "suggestedAdjustments": "Sigue la mini-descarga sugerida por el motor de progresión en hombro.",
  "nextWeekFocus": "Mantén 7+ horas de sueño y prioriza técnica en el primer compuesto."
}
```''',
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = GeminiCoachService(
        settingsRepository: AiSettingsRepository(
          inMemoryApiKey: 'test-secret-key-999',
        ),
        httpClient: mockClient,
      );

      final summary = const WeeklyTrainingSummaryBuilder().build(
        workoutSessions: const <WorkoutSession>[],
        cardioSessions: const <CardioSession>[],
        checkins: const <DailyCheckin>[],
        mobilityLogs: const <MobilityLog>[],
        catalog: initialExerciseSeed,
        now: referenceNow,
      );

      final result = await service.generateWeeklyAnalysis(
        summary,
        locale: 'es',
        now: referenceNow,
      );

      expect(result.success, isTrue);
      expect(capturedHeaderKey, 'test-secret-key-999');
      expect(capturedUrl, isNot(contains('test-secret-key-999')));
      expect(result.analysis!.modelUsed, 'gemini-3.5-flash-lite');
      expect(result.analysis!.weekSummary, contains('PR en press de banca'));
      expect(result.analysis!.attentionPoints, contains('Press militar'));
      expect(result.analysis!.suggestedAdjustments, contains('mini-descarga'));
      expect(result.analysis!.nextWeekFocus, contains('sueño'));
    });
  });

  group('ProgressPage Weekly AI Analysis UI', () {
    testWidgets(
      'shows direct Settings -> AI Coach button when no Gemini API key is configured',
      (WidgetTester tester) async {
        var openedAiSettings = false;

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
                bodyTrackingRepository: BodyTrackingRepository(
                  inMemoryMeasurements: const <BodyMeasurement>[],
                  inMemoryPhotos: const <ProgressPhoto>[],
                ),
                aiSettingsRepository: AiSettingsRepository(
                  useInMemoryStore: true,
                ),
                weeklyAnalysisCacheRepository: WeeklyAnalysisCacheRepository(
                  useInMemoryStore: true,
                ),
                onOpenAiSettings: () => openedAiSettings = true,
                now: referenceNow,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Ir a Ajustes → Coach IA'),
          400,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Análisis semanal con IA'), findsOneWidget);
        expect(find.text('Ir a Ajustes → Coach IA'), findsOneWidget);

        await tester.ensureVisible(find.text('Ir a Ajustes → Coach IA'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ir a Ajustes → Coach IA'));
        await tester.pumpAndSettle();
        expect(openedAiSettings, isTrue);
      },
    );

    testWidgets(
      'previews exact sent JSON, generates 4 structured blocks, and caches locally',
      (WidgetTester tester) async {
        var generateCalls = 0;
        final mockClient = MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode(<String, Object>{
                'models': <Object>[
                  <String, Object>{
                    'name': 'models/gemini-3.5-flash-lite',
                    'displayName': 'Gemini 3.5 Flash Lite',
                    'supportedGenerationMethods': <String>['generateContent'],
                  },
                ],
              }),
              200,
            );
          }
          generateCalls++;
          return http.Response(
            jsonEncode(<String, Object>{
              'candidates': <Object>[
                <String, Object>{
                  'content': <String, Object>{
                    'parts': <Object>[
                      <String, Object>{
                        'text': jsonEncode(<String, String>{
                          'weekSummary': 'Buena adherencia esta semana.',
                          'attentionPoints': 'Volumen bajo en pierna.',
                          'suggestedAdjustments': 'Mantén RIR 2 en compuestos.',
                          'nextWeekFocus': 'Completar 3 sesiones equilibradas.',
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        });

        final aiSettings = AiSettingsRepository(inMemoryApiKey: 'valid-key');
        final coachService = GeminiCoachService(
          settingsRepository: aiSettings,
          httpClient: mockClient,
        );
        final cacheRepo = WeeklyAnalysisCacheRepository(useInMemoryStore: true);

        Widget buildSubject() => MaterialApp(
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
              bodyTrackingRepository: BodyTrackingRepository(
                inMemoryMeasurements: const <BodyMeasurement>[],
                inMemoryPhotos: const <ProgressPhoto>[],
              ),
              aiSettingsRepository: aiSettings,
              geminiCoachService: coachService,
              weeklyAnalysisCacheRepository: cacheRepo,
              now: referenceNow,
            ),
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        // Preview sent data modal works cleanly
        await tester.scrollUntilVisible(
          find.text('Ver datos enviados'),
          400,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Ver datos enviados'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ver datos enviados'));
        await tester.pumpAndSettle();
        expect(find.text('Datos que se enviarán a Gemini'), findsOneWidget);
        expect(
          find.textContaining('completedStrengthSessions'),
          findsOneWidget,
        );

        // Close preview modal
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Generate weekly analysis
        await tester.ensureVisible(find.text('Generar análisis semanal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Generar análisis semanal'));
        await tester.pumpAndSettle();

        expect(generateCalls, 1);
        await tester.scrollUntilVisible(
          find.text('4. Enfoque para la próxima semana'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('1. Resumen de la semana'), findsOneWidget);
        expect(find.text('Buena adherencia esta semana.'), findsOneWidget);
        expect(
          find.text('2. Puntos de atención / Estancamientos'),
          findsOneWidget,
        );
        expect(find.text('3. Ajustes sugeridos'), findsOneWidget);
        expect(find.text('4. Enfoque para la próxima semana'), findsOneWidget);

        // Re-mounting ProgressPage loads the cached analysis without calling Gemini again.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Buena adherencia esta semana.'),
          400,
          scrollable: find.byType(Scrollable).first,
        );

        expect(generateCalls, 1);
        expect(find.text('Buena adherencia esta semana.'), findsOneWidget);
      },
    );
  });
}
