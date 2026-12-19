import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/exercise_adaptation_service.dart';
import 'ai_settings_repository.dart';

/// Respuesta estructurada del Coach (desde Gemini IA o fallback 100% offline).
class CoachAdvice {
  const CoachAdvice({
    required this.message,
    required this.fromAi,
    required this.sourceLabel,
    this.statusNote,
    this.suggestedSwaps = const <String>[],
  });

  final String message;
  final bool fromAi;
  final String sourceLabel;
  final String? statusNote;
  final List<String> suggestedSwaps;
}

/// Cliente REST ligero para Gemini (BYOK) con fallback garantizado al motor offline.
class GeminiCoachService {
  GeminiCoachService({
    AiSettingsRepository? settingsRepository,
    http.Client? httpClient,
    ExerciseAdaptationService? adaptationService,
    this.modelName = defaultModel,
    this.timeout = const Duration(seconds: 12),
  }) : _settingsRepository = settingsRepository ?? AiSettingsRepository(),
       _httpClient = httpClient ?? http.Client(),
       _adaptationService =
           adaptationService ?? const ExerciseAdaptationService();

  static const String defaultModel = 'gemini-2.5-flash';

  final AiSettingsRepository _settingsRepository;
  final http.Client _httpClient;
  final ExerciseAdaptationService _adaptationService;
  final String modelName;
  final Duration timeout;

  /// Sugiere una modificación breve y accionable para la sesión o rutina del día.
  Future<CoachAdvice> askSessionAdjustment({
    required String userQuestion,
    required String sessionTitle,
    required List<Exercise> currentExercises,
    required List<Exercise> catalog,
  }) async {
    final apiKey = await _settingsRepository.getGeminiApiKey();
    final offlineFallback = _buildOfflineSessionAdjustment(
      userQuestion: userQuestion,
      sessionTitle: sessionTitle,
      currentExercises: currentExercises,
      catalog: catalog,
    );

    if (apiKey == null) {
      return CoachAdvice(
        message: offlineFallback.message,
        fromAi: false,
        sourceLabel: 'Motor Offline',
        statusNote: 'Sin API Key configurada · usando motor local.',
        suggestedSwaps: offlineFallback.suggestedSwaps,
      );
    }

    final exerciseSummary = currentExercises.isEmpty
        ? 'Sesión libre sin ejercicios cargados aún.'
        : currentExercises
            .map(
              (e) =>
                  '- ${e.name} (${e.primaryMuscle.label}, ${e.equipment.label}, fatiga ${e.fatigueLevel.label})',
            )
            .join('\n');

    final prompt = '''
Eres el Coach de entrenamiento adaptativo de FormLab. Responde en español, en máximo 4 viñetas breves, claras y accionables (sin introducciones largas ni diagnóstico médico).

Sesión actual: $sessionTitle
Ejercicios de hoy:
$exerciseSummary

Consulta del usuario: "$userQuestion"

Indica qué ajustar hoy (series, descansos o reemplazos seguros) manteniendo el enfoque del entrenamiento.
''';

    return _callGeminiOrFallback(
      apiKey: apiKey,
      prompt: prompt,
      offlineFallback: offlineFallback,
    );
  }

  /// Explica brevemente por qué un reemplazo concreto encaja con el estado de hoy.
  Future<CoachAdvice> explainExerciseSwap({
    required Exercise original,
    required Exercise replacement,
    required SwapReason reason,
    String? userFeelings,
  }) async {
    final apiKey = await _settingsRepository.getGeminiApiKey();
    final offlineMessage = _buildOfflineSwapExplanation(
      original: original,
      replacement: replacement,
      reason: reason,
    );
    final offlineFallback = CoachAdvice(
      message: offlineMessage,
      fromAi: false,
      sourceLabel: 'Motor Offline',
    );

    if (apiKey == null) {
      return CoachAdvice(
        message: offlineMessage,
        fromAi: false,
        sourceLabel: 'Motor Offline',
        statusNote: 'Sin API Key configurada · explicación generada offline.',
      );
    }

    final feelingsLine = (userFeelings != null && userFeelings.trim().isNotEmpty)
        ? 'Cómo se siente el usuario hoy: ${userFeelings.trim()}.'
        : 'Motivo seleccionado: ${reason.label} (${reason.description}).';

    final prompt = '''
Eres el Coach técnico de FormLab. En máximo 3 frases breves en español, explica por qué cambiar "${original.name}" (${original.equipment.label}, fatiga ${original.fatigueLevel.label}) por "${replacement.name}" (${replacement.equipment.label}, fatiga ${replacement.fatigueLevel.label}) es una buena decisión hoy, y añade 1 consejo técnico corto.
$feelingsLine
''';

    return _callGeminiOrFallback(
      apiKey: apiKey,
      prompt: prompt,
      offlineFallback: offlineFallback,
    );
  }

  Future<CoachAdvice> _callGeminiOrFallback({
    required String apiKey,
    required String prompt,
    required CoachAdvice offlineFallback,
  }) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$modelName:generateContent',
    );

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode(<String, Object?>{
              'contents': <Object>[
                <String, Object?>{
                  'role': 'user',
                  'parts': <Object>[
                    <String, String>{'text': prompt},
                  ],
                },
              ],
              'generationConfig': <String, Object?>{
                'temperature': 0.4,
                'maxOutputTokens': 320,
              },
            }),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final text = _extractResponseText(response.body);
        if (text != null && text.isNotEmpty) {
          return CoachAdvice(
            message: text,
            fromAi: true,
            sourceLabel: 'Gemini IA',
            suggestedSwaps: offlineFallback.suggestedSwaps,
          );
        }
      }

      final errorNote = response.statusCode == 401 || response.statusCode == 403
          ? 'API Key inválida o sin permisos · respaldo offline activo.'
          : 'Gemini no disponible (HTTP ${response.statusCode}) · respaldo offline activo.';

      return CoachAdvice(
        message: offlineFallback.message,
        fromAi: false,
        sourceLabel: 'Motor Offline',
        statusNote: errorNote,
        suggestedSwaps: offlineFallback.suggestedSwaps,
      );
    } on TimeoutException {
      return CoachAdvice(
        message: offlineFallback.message,
        fromAi: false,
        sourceLabel: 'Motor Offline',
        statusNote: 'Tiempo de espera agotado · respaldo offline activo.',
        suggestedSwaps: offlineFallback.suggestedSwaps,
      );
    } catch (_) {
      return CoachAdvice(
        message: offlineFallback.message,
        fromAi: false,
        sourceLabel: 'Motor Offline',
        statusNote: 'Sin conexión a internet · respaldo offline activo.',
        suggestedSwaps: offlineFallback.suggestedSwaps,
      );
    }
  }

  String? _extractResponseText(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final candidates = decoded['candidates'];
      if (candidates is! List<dynamic> || candidates.isEmpty) {
        return null;
      }
      final first = candidates.first;
      if (first is! Map<String, dynamic>) {
        return null;
      }
      final content = first['content'];
      if (content is! Map<String, dynamic>) {
        return null;
      }
      final parts = content['parts'];
      if (parts is! List<dynamic> || parts.isEmpty) {
        return null;
      }
      final buffer = StringBuffer();
      for (final part in parts) {
        if (part is Map<String, dynamic> && part['text'] is String) {
          buffer.write(part['text'] as String);
        }
      }
      return buffer.toString().trim();
    } catch (_) {
      return null;
    }
  }

  CoachAdvice _buildOfflineSessionAdjustment({
    required String userQuestion,
    required String sessionTitle,
    required List<Exercise> currentExercises,
    required List<Exercise> catalog,
  }) {
    final normalized = userQuestion.toLowerCase();
    final tips = <String>[];
    final swapHints = <String>[];

    final wantsShort = normalized.contains('30') ||
        normalized.contains('poco tiempo') ||
        normalized.contains('rápid') ||
        normalized.contains('rapid') ||
        normalized.contains('corto');
    final lowBackConcern =
        normalized.contains('espalda') || normalized.contains('lumbar');
    final wristConcern =
        normalized.contains('muñeca') || normalized.contains('muneca');
    final kneeConcern = normalized.contains('rodilla');
    final fatigued = normalized.contains('fatig') ||
        normalized.contains('cansad') ||
        normalized.contains('energ') ||
        normalized.contains('sueño') ||
        normalized.contains('sueno');

    if (wantsShort) {
      tips.add(
        '• Prioriza los primeros 3-4 ejercicios principales de "$sessionTitle" en 3 series efectivas y recorta los descansos a 60-75s.',
      );
    }

    SwapReason? detectedReason;
    if (lowBackConcern) {
      detectedReason = SwapReason.lowBackSafe;
      tips.add(
        '• Evita carga axial sobre la columna hoy: cambia levantamientos libres pesados por variantes con soporte o máquina.',
      );
    } else if (wristConcern) {
      detectedReason = SwapReason.wristFriendly;
      tips.add(
        '• Prioriza agarres neutros (cuerda, martillo o máquina) para descargar la extensión de muñeca.',
      );
    } else if (kneeConcern) {
      detectedReason = SwapReason.kneeFriendly;
      tips.add(
        '• Reduce flexión profunda bajo alta carga y favorece patrones de bisagra de cadera o trabajo guiado cómodo.',
      );
    } else if (fatigued) {
      detectedReason = SwapReason.lowerFatigue;
      tips.add(
        '• Deja 2 repeticiones en reserva (RIR 2) y reemplaza ejercicios de fatiga alta por opciones guiadas o de menor demanda sistémica.',
      );
    }

    if (detectedReason != null && currentExercises.isNotEmpty) {
      final excluded = currentExercises.map((e) => e.id).toSet();
      for (final exercise in currentExercises) {
        final needsSwap = switch (detectedReason) {
          SwapReason.lowerFatigue => exercise.fatigueLevel == FatigueLevel.high,
          SwapReason.lowBackSafe ||
          SwapReason.wristFriendly ||
          SwapReason.kneeFriendly =>
            !exercise.jointFriendlyTags.contains(detectedReason.jointTag!),
          SwapReason.equipmentUnavailable => true,
        };
        if (!needsSwap) {
          continue;
        }
        final alts = _adaptationService.findSwapAlternatives(
          current: exercise,
          catalog: catalog,
          reason: detectedReason,
          excludeExerciseIds: excluded,
          limit: 1,
        );
        if (alts.isNotEmpty) {
          final alt = alts.first.exercise;
          swapHints.add('${exercise.name} → ${alt.name}');
          if (swapHints.length >= 2) {
            break;
          }
        }
      }
      if (swapHints.isNotEmpty) {
        tips.add('• Cambios sugeridos: ${swapHints.join(' · ')}.');
      }
    }

    if (tips.isEmpty) {
      tips.add(
        '• Mantén técnica limpia en "$sessionTitle" con 1-2 repeticiones en reserva y usa el botón "Cambiar" si algún equipo está ocupado.',
      );
      if (currentExercises.length >= 4) {
        tips.add(
          '• Si necesitas acortar la sesión, enfócate en los 4 primeros ejercicios compuestos y deja el aislamiento como opcional.',
        );
      }
    }

    return CoachAdvice(
      message: tips.join('\n'),
      fromAi: false,
      sourceLabel: 'Motor Offline',
      suggestedSwaps: List<String>.unmodifiable(swapHints),
    );
  }

  String _buildOfflineSwapExplanation({
    required Exercise original,
    required Exercise replacement,
    required SwapReason reason,
  }) {
    final cue = replacement.postureCues.isNotEmpty
        ? replacement.postureCues.first
        : 'Controla el recorrido y mantén estabilidad postural.';

    return switch (reason) {
      SwapReason.equipmentUnavailable =>
        'Cambiar ${original.name} por ${replacement.name} mantiene el estímulo en ${replacement.primaryMuscle.label} (${replacement.movementPattern.label}) usando ${replacement.equipment.label}. Consejo: $cue',
      SwapReason.lowerFatigue =>
        '${replacement.name} trabaja ${replacement.primaryMuscle.label} con fatiga ${replacement.fatigueLevel.label.toLowerCase()}, ayudándote a cumplir el volumen sin sobrecargar tu sistema nervioso. Consejo: $cue',
      SwapReason.lowBackSafe ||
      SwapReason.wristFriendly ||
      SwapReason.kneeFriendly =>
        '${replacement.name} está etiquetado como "${JointFriendlyTags.labelFor(reason.jointTag!)}" mientras conserva trabajo útil sobre ${replacement.primaryMuscle.label}. Consejo: $cue',
    };
  }
}
