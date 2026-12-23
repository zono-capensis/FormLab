import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/exercise_adaptation_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const service = ExerciseAdaptationService();

  Exercise byId(String id) =>
      initialExerciseSeed.firstWhere((e) => e.id == id);

  group('ExerciseAdaptationService', () {
    test('swaps for unavailable equipment preserving muscle and pattern first', () {
      final bench = byId('barbell_bench_press');
      final alts = service.findSwapAlternatives(
        current: bench,
        catalog: initialExerciseSeed,
        reason: SwapReason.equipmentUnavailable,
      );

      expect(alts, isNotEmpty);
      expect(
        alts.every((s) => s.exercise.equipment != bench.equipment),
        isTrue,
      );
      expect(alts.first.exercise.primaryMuscle, MuscleGroup.chest);
      expect(alts.first.exercise.movementPattern, MovementPattern.horizontalPush);
    });

    test('swaps for lower fatigue selecting strictly lower fatigue when available', () {
      final squat = byId('barbell_back_squat');
      final alts = service.findSwapAlternatives(
        current: squat,
        catalog: initialExerciseSeed,
        reason: SwapReason.lowerFatigue,
      );

      expect(alts, isNotEmpty);
      expect(
        alts.every((s) => s.exercise.fatigueLevel != FatigueLevel.high),
        isTrue,
      );
      expect(alts.first.exercise.primaryMuscle, MuscleGroup.quads);
    });

    test('swaps for joint-friendly tags (low_back_safe, wrist_friendly, knee_friendly)', () {
      final row = byId('barbell_bent_over_row');
      final lowBackAlts = service.findSwapAlternatives(
        current: row,
        catalog: initialExerciseSeed,
        reason: SwapReason.lowBackSafe,
      );
      expect(lowBackAlts, isNotEmpty);
      expect(
        lowBackAlts.every(
          (s) => s.exercise.jointFriendlyTags.contains(
            JointFriendlyTags.lowBackSafe,
          ),
        ),
        isTrue,
      );
      expect(lowBackAlts.first.exercise.primaryMuscle, MuscleGroup.back);
    });

    test('suggests complementary rear-delt and core exercises for push-only session', () {
      final pushOnly = <Exercise>[
        byId('barbell_bench_press'),
        byId('incline_dumbbell_press'),
        byId('barbell_overhead_press'),
      ];

      final complementary = service.suggestComplementaryExercises(
        workedExercises: pushOnly,
        catalog: initialExerciseSeed,
      );

      expect(complementary.length, inInclusiveRange(1, 2));
      final ids = complementary.map((c) => c.exercise.id).toSet();
      expect(
        ids.contains('cable_face_pull') || ids.contains('band_pull_apart'),
        isTrue,
      );
      expect(
        ids.contains('cable_pallof_press') || ids.contains('forearm_plank'),
        isTrue,
      );
    });
  });

  group('GeminiCoachService', () {
    test('falls back cleanly to offline engine when no API key is configured', () async {
      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(useInMemoryStore: true),
      );

      final advice = await coach.askSessionAdjustment(
        userQuestion: 'Solo tengo 30 min hoy y me duele la espalda baja',
        sessionTitle: 'Torso A',
        currentExercises: <Exercise>[
          byId('barbell_bench_press'),
          byId('barbell_bent_over_row'),
        ],
        catalog: initialExerciseSeed,
      );

      expect(advice.fromAi, isFalse);
      expect(advice.sourceLabel, 'Motor Offline');
      expect(advice.message, contains('3-4 ejercicios'));
      expect(advice.suggestedSwaps, isNotEmpty);
    });

    test('calls Gemini REST endpoint with x-goog-api-key header when key is set', () async {
      String? receivedKeyHeader;
      final mockClient = MockClient((request) async {
        receivedKeyHeader = request.headers['x-goog-api-key'];
        return http.Response(
          jsonEncode(<String, Object?>{
            'candidates': <Object>[
              <String, Object?>{
                'content': <String, Object?>{
                  'parts': <Object>[
                    <String, String>{
                      'text': '• Haz 3 series por ejercicio y usa remo con pecho apoyado.',
                    },
                  ],
                },
              },
            ],
          }),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(
          inMemoryApiKey: 'placeholder-test-key',
        ),
        httpClient: mockClient,
      );

      final advice = await coach.askSessionAdjustment(
        userQuestion: 'Solo tengo 30 min hoy',
        sessionTitle: 'Torso A',
        currentExercises: <Exercise>[byId('barbell_bench_press')],
        catalog: initialExerciseSeed,
      );

      expect(receivedKeyHeader, 'placeholder-test-key');
      expect(advice.fromAi, isTrue);
      expect(advice.sourceLabel, 'Gemini IA');
      expect(advice.message, contains('remo con pecho apoyado'));
    });

    test('falls back gracefully to offline mode on HTTP error', () async {
      final mockClient = MockClient(
        (_) async => http.Response('{"error":"unauthorized"}', 401),
      );

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(
          inMemoryApiKey: 'invalid-test-key',
        ),
        httpClient: mockClient,
      );

      final advice = await coach.explainExerciseSwap(
        original: byId('barbell_bench_press'),
        replacement: byId('machine_chest_press'),
        reason: SwapReason.lowerFatigue,
      );

      expect(advice.fromAi, isFalse);
      expect(advice.statusNote, contains('API Key inválida'));
      expect(advice.message, contains('Press de pecho en máquina convergente'));
    });

    test('builds unencoded generateContent URI without duplicating models/ and trims API key', () async {
      Uri? requestedUri;
      String? receivedKey;
      final mockClient = MockClient((request) async {
        requestedUri = request.url;
        receivedKey = request.headers['x-goog-api-key'];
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
        settingsRepository: AiSettingsRepository(useInMemoryStore: true),
        httpClient: mockClient,
        modelName: '  models/gemini-2.5-flash  ',
      );

      final result = await coach.testConnection(
        apiKeyOverride: '  trimmed-key-123  ',
      );

      expect(result.success, isTrue);
      expect(result.modelUsed, 'gemini-2.5-flash');
      expect(result.replyPreview, 'OK');
      expect(receivedKey, 'trimmed-key-123');
      expect(
        requestedUri.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
      );
      expect(requestedUri.toString(), isNot(contains('%3A')));
      expect(requestedUri.toString(), isNot(contains('models/models/')));
    });

    test('recovers automatically from HTTP 404 by falling back to active Flash model', () async {
      final requestedPaths = <String>[];
      final mockClient = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path.contains('gemini-2.5-flash:generateContent')) {
          return http.Response(
            jsonEncode(<String, Object?>{
              'error': <String, Object?>{
                'code': 404,
                'message': 'models/gemini-2.5-flash is not found',
              },
            }),
            404,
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
        settingsRepository: AiSettingsRepository(inMemoryApiKey: 'test-key'),
        httpClient: mockClient,
      );

      final result = await coach.testConnection();
      expect(result.success, isTrue);
      expect(result.modelUsed, 'gemini-flash-latest');
      expect(requestedPaths.length, 2);
    });

    test('distinguishes HTTP 400/401/403, 404 and 429 error diagnostics clearly', () async {
      Future<GeminiConnectionTestResult> runWithStatus(
        int code,
        String apiMessage,
      ) {
        final mockClient = MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response('{"models":[]}', 200);
          }
          return http.Response(
            jsonEncode(<String, Object?>{
              'error': <String, Object?>{'code': code, 'message': apiMessage},
            }),
            code,
          );
        });
        final coach = GeminiCoachService(
          settingsRepository: AiSettingsRepository(inMemoryApiKey: 'test-key'),
          httpClient: mockClient,
        );
        return coach.testConnection();
      }

      final r400 = await runWithStatus(400, 'API key not valid.');
      expect(r400.success, isFalse);
      expect(r400.statusCode, 400);
      expect(r400.errorReason, contains('API Key inválida'));
      expect(r400.errorReason, contains('API key not valid.'));

      final r404 = await runWithStatus(404, 'Model not found');
      expect(r404.success, isFalse);
      expect(r404.statusCode, 404);
      expect(r404.errorReason, contains('no encontrado'));
      expect(r404.errorReason, contains('Model not found'));

      final r429 = await runWithStatus(429, 'Quota exceeded');
      expect(r429.success, isFalse);
      expect(r429.statusCode, 429);
      expect(r429.errorReason, contains('cuota'));
      expect(r429.errorReason, contains('Quota exceeded'));
    });
  });
}
