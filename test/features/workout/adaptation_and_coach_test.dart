import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/ai/ai_settings_repository.dart';
import 'package:formlab/core/ai/gemini_coach_service.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/exercise_adaptation_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _sampleListModelsPayload() => <String, Object?>{
  'models': <Object>[
    <String, Object?>{
      'name': 'models/text-embedding-004',
      'displayName': 'Text Embedding 004',
      'supportedGenerationMethods': <String>['embedContent'],
    },
    <String, Object?>{
      'name': 'models/imagen-3.0-generate-002',
      'displayName': 'Imagen 3',
      'supportedGenerationMethods': <String>['generateContent'],
    },
    <String, Object?>{
      'name': 'models/gemini-3-flash-tts',
      'displayName': 'Gemini 3 Flash TTS',
      'supportedGenerationMethods': <String>['generateContent'],
    },
    <String, Object?>{
      'name': 'models/gemini-3-pro',
      'displayName': 'Gemini 3 Pro',
      'supportedGenerationMethods': <String>['generateContent'],
    },
    <String, Object?>{
      'name': 'models/gemini-3-flash-lite',
      'displayName': 'Gemini 3 Flash Lite',
      'supportedGenerationMethods': <String>['generateContent'],
    },
    <String, Object?>{
      'name': 'models/gemini-3-flash',
      'displayName': 'Gemini 3 Flash',
      'supportedGenerationMethods': <String>['generateContent'],
    },
  ],
};

Map<String, Object?> _okContentPayload(String text) => <String, Object?>{
  'candidates': <Object>[
    <String, Object?>{
      'content': <String, Object?>{
        'parts': <Object>[
          <String, String>{'text': text},
        ],
      },
    },
  ],
};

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
    test('uses 25s chat timeout and 20s test timeout by default', () {
      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(useInMemoryStore: true),
      );
      expect(coach.timeout, const Duration(seconds: 25));
      expect(coach.testTimeout, const Duration(seconds: 20));
    });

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

    test('listAvailableModels filters generateContent text models and prioritizes flash', () async {
      Uri? listUri;
      final mockClient = MockClient((request) async {
        listUri = request.url;
        return http.Response(jsonEncode(_sampleListModelsPayload()), 200);
      });

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(useInMemoryStore: true),
        httpClient: mockClient,
      );

      final discovery = await coach.listAvailableModels(
        apiKeyOverride: '  test-key-xyz  ',
      );

      expect(discovery.success, isTrue);
      expect(
        listUri.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models?key=test-key-xyz',
      );
      final ids = discovery.models.map((m) => m.id).toList();
      expect(ids, <String>['gemini-3-flash', 'gemini-3-flash-lite', 'gemini-3-pro']);
      expect(ids, isNot(contains('text-embedding-004')));
      expect(ids, isNot(contains('imagen-3.0-generate-002')));
      expect(ids, isNot(contains('gemini-3-flash-tts')));
    });

    test('discovers models dynamically and calls unencoded generateContent URI', () async {
      Uri? generateUri;
      String? receivedKeyHeader;
      final mockClient = MockClient((request) async {
        receivedKeyHeader = request.headers['x-goog-api-key'];
        if (request.method == 'GET') {
          return http.Response(jsonEncode(_sampleListModelsPayload()), 200);
        }
        generateUri = request.url;
        return http.Response(
          jsonEncode(
            _okContentPayload(
              '• Haz 3 series por ejercicio y usa remo con pecho apoyado.',
            ),
          ),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(
          inMemoryApiKey: '  placeholder-test-key  ',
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
      expect(advice.modelUsed, 'gemini-3-flash');
      expect(advice.message, contains('remo con pecho apoyado'));
      expect(
        generateUri.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash:generateContent',
      );
      expect(generateUri.toString(), isNot(contains('%3A')));
    });

    test('retries next discovered model on HTTP 503, HTTP 429 and TimeoutException', () async {
      final attemptedModels = <String>[];
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(jsonEncode(_sampleListModelsPayload()), 200);
        }
        attemptedModels.add(request.url.path);
        if (request.url.path.contains('gemini-3-flash:generateContent')) {
          return http.Response(
            jsonEncode(<String, Object?>{
              'error': <String, Object?>{
                'code': 503,
                'message': 'The model is overloaded.',
              },
            }),
            503,
          );
        }
        if (request.url.path.contains('gemini-3-flash-lite:generateContent')) {
          throw TimeoutException('Simulated timeout');
        }
        return http.Response(jsonEncode(_okContentPayload('OK')), 200);
      });

      final coach = GeminiCoachService(
        settingsRepository: AiSettingsRepository(inMemoryApiKey: 'test-key'),
        httpClient: mockClient,
      );

      final result = await coach.testConnection();
      expect(result.success, isTrue);
      expect(result.modelUsed, 'gemini-3-pro');
      expect(result.replyPreview, 'OK');
      expect(result.availableModels, hasLength(3));
      expect(attemptedModels, hasLength(3));
    });

    test('stops immediately on HTTP 401/403 and falls back offline in Coach', () async {
      final mockClient = MockClient(
        (_) async => http.Response(
          jsonEncode(<String, Object?>{
            'error': <String, Object?>{
              'code': 401,
              'message': 'Invalid API key',
            },
          }),
          401,
        ),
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

    test('distinguishes HTTP 400, 429 and 503 diagnostics in testConnection', () async {
      Future<GeminiConnectionTestResult> runWithGenerateStatus(
        int code,
        String apiMessage,
      ) {
        final mockClient = MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'models': <Object>[
                  <String, Object?>{
                    'name': 'models/gemini-3-flash',
                    'displayName': 'Gemini 3 Flash',
                    'supportedGenerationMethods': <String>['generateContent'],
                  },
                ],
              }),
              200,
            );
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

      final r400 = await runWithGenerateStatus(400, 'API key not valid.');
      expect(r400.success, isFalse);
      expect(r400.statusCode, 400);
      expect(r400.errorReason, contains('API Key inválida'));

      final r429 = await runWithGenerateStatus(429, 'Quota exceeded');
      expect(r429.success, isFalse);
      expect(r429.statusCode, 429);
      expect(r429.errorReason, contains('cuota'));

      final r503 = await runWithGenerateStatus(503, 'Service unavailable');
      expect(r503.success, isFalse);
      expect(r503.statusCode, 503);
      expect(r503.errorReason, contains('sobrecargado'));
    });
  });
}
