import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/profile/user_body_profile.dart';
import 'package:formlab/core/profile/user_profile_repository.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/cardio_repository.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/mesocycle_repository.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/data/workout_session_repository.dart';
import 'package:formlab/features/workout/domain/active_workout_draft.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/workout_session.dart';
import 'package:formlab/features/workout/presentation/active_workout_screen.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _InMemorySecureKeyStore implements SecureKeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    data.remove(key);
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SQLite v8 ActiveWorkoutDraft persistence', () {
    test('saves, recovers and clears active workout draft in SQLite', () async {
      final db = AppDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      final repo = WorkoutSessionRepository(database: db);
      expect(await repo.getActiveDraft(), isNull);

      final startedAt = DateTime.utc(2026, 12, 27, 18, 0);
      final draft = ActiveWorkoutDraft(
        routineId: 3,
        routineDayIndex: 1,
        routineDayName: 'Torso A',
        startedAt: startedAt,
        updatedAt: startedAt.add(const Duration(minutes: 12)),
        notes: 'Buen ritmo',
        entries: <DraftExerciseEntry>[
          DraftExerciseEntry(
            exerciseId: 'barbell_bench_press',
            displayName: 'Press de banca plano con barra',
            targetRepsLabel: '8-10',
            targetRepMin: 8,
            targetRepMax: 10,
            weightIncrementKg: 2.5,
            restSeconds: 90,
            supersetGroupId: 'A',
            sets: <DraftSetEntry>[
              DraftSetEntry(
                setNumber: 1,
                defaultReps: 8,
                weightText: '65',
                repsText: '9',
                setType: WorkoutSetType.normal,
                rir: 2,
                isCompleted: true,
                completedAt: startedAt.add(const Duration(minutes: 5)),
              ),
              const DraftSetEntry(
                setNumber: 2,
                defaultReps: 8,
                weightText: '65',
                repsText: '',
                setType: WorkoutSetType.dropset,
              ),
            ],
          ),
        ],
      );

      await repo.saveActiveDraft(draft);

      final restored = await repo.getActiveDraft();
      expect(restored, isNotNull);
      expect(restored!.routineId, 3);
      expect(restored.routineDayIndex, 1);
      expect(restored.routineDayName, 'Torso A');
      expect(restored.notes, 'Buen ritmo');
      expect(restored.completedSetsCount, 1);
      expect(restored.entries, hasLength(1));
      expect(restored.entries.first.supersetGroupId, 'A');
      expect(restored.entries.first.sets.first.weightText, '65');
      expect(restored.entries.first.sets.first.repsText, '9');
      expect(restored.entries.first.sets.first.rir, 2);
      expect(restored.entries.first.sets[1].setType, WorkoutSetType.dropset);

      await repo.clearActiveDraft();
      expect(await repo.getActiveDraft(), isNull);
    });
  });

  group('Gemini API key secure migration & header-only auth', () {
    test('migrates legacy SharedPreferences key to secure storage once and deletes plaintext copy', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AiSettingsRepository.legacyGeminiApiKeyPref: '  legacy-api-key-999  ',
      });
      final secureStore = _InMemorySecureKeyStore();
      final repo = AiSettingsRepository(secureStore: secureStore);

      final loaded = await repo.getGeminiApiKey();
      expect(loaded, 'legacy-api-key-999');
      expect(
        secureStore.data[AiSettingsRepository.secureGeminiApiKeyKey],
        'legacy-api-key-999',
      );

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(AiSettingsRepository.legacyGeminiApiKeyPref),
        isNull,
      );

      // Saving a new key updates secure storage and never writes to SharedPreferences.
      await repo.saveGeminiApiKey('new-secure-key-123');
      expect(
        secureStore.data[AiSettingsRepository.secureGeminiApiKeyKey],
        'new-secure-key-123',
      );
      expect(
        prefs.getString(AiSettingsRepository.legacyGeminiApiKeyPref),
        isNull,
      );
    });

    test('GeminiCoachService sends x-goog-api-key header and never puts key in URL query', () async {
      final seenRequests = <http.Request>[];
      final mockClient = MockClient((request) async {
        seenRequests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode(<String, Object?>{
              'models': <Object>[
                <String, Object?>{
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
          jsonEncode(<String, Object?>{
            'candidates': <Object>[
              <String, Object?>{
                'content': <String, Object?>{
                  'parts': <Object>[
                    <String, String>{'text': 'OK'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(
          inMemoryApiKey: 'secret-header-only-key',
        ),
        httpClient: mockClient,
      );

      final result = await coach.testConnection();
      expect(result.success, isTrue);
      expect(seenRequests, hasLength(2));
      for (final req in seenRequests) {
        expect(req.url.queryParameters.containsKey('key'), isFalse);
        expect(req.url.toString(), isNot(contains('secret-header-only-key')));
        expect(req.headers['x-goog-api-key'], 'secret-header-only-key');
      }
    });
  });

  group('Active workout draft auto-save & WorkoutPage resume banner UI', () {
    testWidgets(
      'persists completed set as draft, shows resume banner, restores set and clears draft on finish',
      (tester) async {
        final bench = initialExerciseSeed.firstWhere(
          (e) => e.id == 'barbell_bench_press',
        );
        final day = RoutineDay(
          dayIndex: 1,
          dayName: 'Torso A',
          exercises: <RoutineExercise>[
            RoutineExercise(
              routineId: 1,
              dayIndex: 1,
              dayName: 'Torso A',
              exerciseId: bench.id,
              orderIndex: 0,
              targetSets: 2,
              targetReps: '8-10',
              restSeconds: 60,
              exercise: bench,
            ),
          ],
        );
        final routine = Routine(
          id: 1,
          name: 'Fuerza Base',
          description: 'Plan prueba',
          goal: RoutineGoal.hypertrophy,
          daysPerWeek: 4,
          estimatedMinutes: 45,
          isGenerated: false,
          createdAt: DateTime.utc(2026, 12, 27),
          days: <RoutineDay>[day],
        );

        final sessionRepo = WorkoutSessionRepository(
          inMemorySessions: <WorkoutSession>[],
        );
        final exerciseRepo = ExerciseRepository(
          fallbackExercises: initialExerciseSeed,
        );
        final routineRepo = RoutineRepository(
          inMemoryRoutines: <Routine>[routine],
        );
        final profileRepo = UserProfileRepository(
          inMemoryProfile: const UserBodyProfile(),
        );

        // 1. Start session, complete a set, simulate OS killing app without finishing.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ActiveWorkoutScreen(
              routine: routine,
              routineDay: day,
              sessionRepository: sessionRepo,
              exerciseRepository: exerciseRepo,
              routineRepository: routineRepo,
              userProfileRepository: profileRepo,
              mesocycleRepository: MesocycleRepository(
                inMemoryMesocycles: const [],
              ),
              coachService: GeminiCoachService(
                settingsRepository: AiSettingsRepository(
                  useInMemoryStore: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Completar serie').first);
        await tester.pump(const Duration(milliseconds: 300));

        final savedDraft = await sessionRepo.getActiveDraft();
        expect(savedDraft, isNotNull);
        expect(savedDraft!.routineDayName, 'Torso A');
        expect(savedDraft.completedSetsCount, 1);

        // 2. Re-open WorkoutPage and verify unfinished session banner appears.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WorkoutPage(
                exerciseRepository: exerciseRepo,
                routineRepository: routineRepo,
                sessionRepository: sessionRepo,
                cardioRepository: CardioRepository(
                  inMemorySessions: <CardioSession>[],
                ),
                mesocycleRepository: MesocycleRepository(
                  inMemoryMesocycles: const [],
                ),
                userProfileRepository: profileRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tienes una sesión sin finalizar'), findsOneWidget);
        expect(find.text('Reanudar'), findsOneWidget);
        expect(find.text('Descartar'), findsOneWidget);

        // 3. Tap Resume -> restores completed set and finishes cleanly, clearing draft.
        await tester.tap(find.text('Reanudar'));
        await tester.pumpAndSettle();
        expect(find.text('Torso A'), findsOneWidget);

        await tester.tap(find.text('Terminar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(await sessionRepo.getActiveDraft(), isNull);
        expect(await sessionRepo.getRecentSessions(), hasLength(1));
      },
    );
  });
}
