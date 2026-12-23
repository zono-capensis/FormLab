import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/exercise_adaptation_service.dart';
import 'ai_settings_repository.dart';

/// Descriptor de un modelo descubierto dinámicamente desde Gemini `listModels`.
class GeminiModelInfo {
  const GeminiModelInfo({
    required this.id,
    required this.displayName,
  });

  /// Identificador sin el prefijo `models/` (ej. `gemini-flash-latest`).
  final String id;
  final String displayName;

  bool get isFlash => id.toLowerCase().contains('flash');
}

/// Resultado del descubrimiento dinámico de modelos compatibles con `generateContent`.
class GeminiModelDiscoveryResult {
  const GeminiModelDiscoveryResult({
    required this.success,
    this.models = const <GeminiModelInfo>[],
    this.statusCode,
    this.errorReason,
  });

  final bool success;
  final List<GeminiModelInfo> models;
  final int? statusCode;
  final String? errorReason;
}

/// Respuesta estructurada del Coach (desde Gemini IA o fallback 100% offline).
class CoachAdvice {
  const CoachAdvice({
    required this.message,
    required this.fromAi,
    required this.sourceLabel,
    this.modelUsed,
    this.statusNote,
    this.suggestedSwaps = const <String>[],
  });

  final String message;
  final bool fromAi;
  final String sourceLabel;

  /// Identificador exacto del modelo Gemini que respondió (cuando `fromAi == true`).
  final String? modelUsed;
  final String? statusNote;
  final List<String> suggestedSwaps;
}

/// Resultado de la prueba directa de conectividad y descubrimiento desde Ajustes.
class GeminiConnectionTestResult {
  const GeminiConnectionTestResult({
    required this.success,
    required this.modelUsed,
    this.availableModels = const <GeminiModelInfo>[],
    this.statusCode,
    this.replyPreview,
    this.errorReason,
    this.missingKey = false,
  });

  final bool success;
  final String modelUsed;
  final List<GeminiModelInfo> availableModels;
  final int? statusCode;
  final String? replyPreview;
  final String? errorReason;
  final bool missingKey;
}

/// Cliente REST ligero para Gemini (BYOK) con descubrimiento dinámico de modelos
/// (`listModels`), timeouts configurables (`25s` chat / `20s` prueba) y fallback
/// automático ante `HTTP 503`, `HTTP 429`, `HTTP 404` o `TimeoutException`.
class GeminiCoachService {
  GeminiCoachService({
    AiSettingsRepository? settingsRepository,
    http.Client? httpClient,
    ExerciseAdaptationService? adaptationService,
    this.modelName,
    this.timeout = defaultChatTimeout,
    this.testTimeout = defaultTestTimeout,
  }) : _settingsRepository = settingsRepository ?? AiSettingsRepository(),
       _httpClient = httpClient ?? http.Client(),
       _adaptationService =
           adaptationService ?? const ExerciseAdaptationService();

  static const Duration defaultChatTimeout = Duration(seconds: 25);
  static const Duration defaultTestTimeout = Duration(seconds: 20);

  /// Alias dinámico de respaldo únicamente si el usuario no pasó por `listModels`
  /// o el endpoint de listado no devolvió candidatos.
  static const String fallbackDynamicAlias = 'gemini-flash-latest';

  final AiSettingsRepository _settingsRepository;
  final http.Client _httpClient;
  final ExerciseAdaptationService _adaptationService;

  /// Modelo explícito opcional (si es `null`, se usa el modelo guardado por el
  /// usuario o el primer modelo `flash` descubierto dinámicamente).
  final String? modelName;
  final Duration timeout;
  final Duration testTimeout;

  String? _cachedApiKey;
  List<GeminiModelInfo> _cachedModels = const <GeminiModelInfo>[];

  /// Normaliza el identificador del modelo eliminando espacios y prefijos
  /// duplicados `models/` para evitar rutas mal formadas (`/models/models/...`).
  static String normalizeModelName(String raw) {
    var cleaned = raw.trim();
    while (cleaned.startsWith('models/')) {
      cleaned = cleaned.substring('models/'.length).trim();
    }
    return cleaned;
  }

  /// Construye la URI exacta de `generateContent` sin codificar `:` como `%3A`.
  static Uri buildGenerateContentUri(String model) {
    final normalized = normalizeModelName(model);
    return Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '$normalized:generateContent',
    );
  }

  /// Construye la URI de `listModels` pasando la llave recortada como parámetro `key`.
  static Uri buildListModelsUri(String apiKey) {
    final encodedKey = Uri.encodeQueryComponent(apiKey.trim());
    return Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models?key=$encodedKey',
    );
  }

  /// Selecciona automáticamente el primer modelo disponible de la familia `flash`
  /// (o el primero compatible si ninguno pertenece a la familia `flash`).
  static GeminiModelInfo? pickPreferredFlashModel(
    List<GeminiModelInfo> models,
  ) {
    if (models.isEmpty) {
      return null;
    }
    for (final model in models) {
      if (model.isFlash) {
        return model;
      }
    }
    return models.first;
  }

  /// Descubre dinámicamente los modelos compatibles con `generateContent`
  /// excluyendo modelos de embedding, imagen, video o audio puro.
  Future<GeminiModelDiscoveryResult> listAvailableModels({
    String? apiKeyOverride,
    Duration? requestTimeout,
  }) async {
    final rawKey = (apiKeyOverride != null && apiKeyOverride.trim().isNotEmpty)
        ? apiKeyOverride.trim()
        : (await _settingsRepository.getGeminiApiKey())?.trim();

    if (rawKey == null || rawKey.isEmpty) {
      return const GeminiModelDiscoveryResult(
        success: false,
        errorReason: 'Falta la API Key de Gemini.',
      );
    }

    final effectiveTimeout = requestTimeout ?? testTimeout;
    final uri = buildListModelsUri(rawKey);

    try {
      final response = await _httpClient
          .get(
            uri,
            headers: <String, String>{
              'x-goog-api-key': rawKey,
            },
          )
          .timeout(effectiveTimeout);

      if (response.statusCode != 200) {
        final apiMessage = _extractApiErrorMessage(response.body);
        final formatted = _formatHttpError(
          statusCode: response.statusCode,
          model: 'listModels',
          apiMessage: apiMessage,
        );
        return GeminiModelDiscoveryResult(
          success: false,
          statusCode: response.statusCode,
          errorReason: formatted.detailed,
        );
      }

      final models = _parseCompatibleModels(response.body);
      _cachedApiKey = rawKey;
      _cachedModels = models;

      if (models.isEmpty) {
        return const GeminiModelDiscoveryResult(
          success: false,
          statusCode: 200,
          errorReason:
              'No se encontraron modelos de texto compatibles con generateContent para esta API Key.',
        );
      }

      return GeminiModelDiscoveryResult(
        success: true,
        models: models,
        statusCode: 200,
      );
    } on TimeoutException {
      return GeminiModelDiscoveryResult(
        success: false,
        errorReason:
            'Tiempo de espera agotado al listar modelos (${effectiveTimeout.inSeconds}s).',
      );
    } catch (error) {
      return GeminiModelDiscoveryResult(
        success: false,
        errorReason: 'Sin conexión a internet ($error).',
      );
    }
  }

  /// Prueba la API Key desde Ajustes:
  /// 1. Verifica la llave listando dinámicamente los modelos compatibles (`listModels`).
  /// 2. Usa el modelo elegido por el usuario (o auto-selecciona el primero `flash`).
  /// 3. Envía `"Responde solo: OK"` con timeout de `20s`, reintentando con el
  ///    siguiente modelo compatible si ocurre `503`, `429`, `404` o `TimeoutException`.
  Future<GeminiConnectionTestResult> testConnection({
    String? apiKeyOverride,
    String? preferredModel,
  }) async {
    final rawKey = (apiKeyOverride != null && apiKeyOverride.trim().isNotEmpty)
        ? apiKeyOverride.trim()
        : (await _settingsRepository.getGeminiApiKey())?.trim();

    if (rawKey == null || rawKey.isEmpty) {
      return const GeminiConnectionTestResult(
        success: false,
        modelUsed: '',
        missingKey: true,
      );
    }

    final discovery = await listAvailableModels(
      apiKeyOverride: rawKey,
      requestTimeout: testTimeout,
    );

    if (!discovery.success) {
      return GeminiConnectionTestResult(
        success: false,
        modelUsed: '',
        statusCode: discovery.statusCode,
        errorReason: discovery.errorReason,
      );
    }

    final savedModel = await _settingsRepository.getSelectedGeminiModel();
    final requestedPreferred = preferredModel ?? savedModel ?? modelName;
    final candidates = _buildOrderedCandidates(
      discovered: discovery.models,
      preferredModel: requestedPreferred,
    );

    final attempt = await _executeWithModelFallback(
      apiKey: rawKey,
      candidates: candidates,
      prompt: 'Responde solo: OK',
      maxOutputTokens: 24,
      temperature: 0.0,
      requestTimeout: testTimeout,
    );

    if (attempt.succeeded) {
      return GeminiConnectionTestResult(
        success: true,
        modelUsed: attempt.modelUsed,
        availableModels: discovery.models,
        statusCode: 200,
        replyPreview: attempt.text,
      );
    }

    return GeminiConnectionTestResult(
      success: false,
      modelUsed: attempt.modelUsed,
      availableModels: discovery.models,
      statusCode: attempt.statusCode,
      errorReason: attempt.detailedReason,
    );
  }

  /// Sugiere una modificación breve y accionable para la sesión o rutina del día.
  Future<CoachAdvice> askSessionAdjustment({
    required String userQuestion,
    required String sessionTitle,
    required List<Exercise> currentExercises,
    required List<Exercise> catalog,
  }) async {
    final apiKey = (await _settingsRepository.getGeminiApiKey())?.trim();
    final offlineFallback = _buildOfflineSessionAdjustment(
      userQuestion: userQuestion,
      sessionTitle: sessionTitle,
      currentExercises: currentExercises,
      catalog: catalog,
    );

    if (apiKey == null || apiKey.isEmpty) {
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
    final apiKey = (await _settingsRepository.getGeminiApiKey())?.trim();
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

    if (apiKey == null || apiKey.isEmpty) {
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
    final cleanKey = apiKey.trim();
    final savedModel = await _settingsRepository.getSelectedGeminiModel();
    final preferred = savedModel ?? modelName;

    List<GeminiModelInfo> discovered =
        _cachedApiKey == cleanKey ? _cachedModels : const <GeminiModelInfo>[];

    if (discovered.isEmpty) {
      final discovery = await listAvailableModels(
        apiKeyOverride: cleanKey,
        requestTimeout: timeout,
      );
      if (discovery.success) {
        discovered = discovery.models;
      } else if (discovery.statusCode == 400 ||
          discovery.statusCode == 401 ||
          discovery.statusCode == 403) {
        return CoachAdvice(
          message: offlineFallback.message,
          fromAi: false,
          sourceLabel: 'Motor Offline',
          statusNote:
              'API Key inválida o sin permisos (HTTP ${discovery.statusCode}) · respaldo offline activo.',
          suggestedSwaps: offlineFallback.suggestedSwaps,
        );
      }
    }

    final candidates = _buildOrderedCandidates(
      discovered: discovered,
      preferredModel: preferred,
    );

    final attempt = await _executeWithModelFallback(
      apiKey: cleanKey,
      candidates: candidates,
      prompt: prompt,
      maxOutputTokens: 320,
      temperature: 0.4,
      requestTimeout: timeout,
    );

    if (attempt.succeeded && attempt.text != null && attempt.text!.isNotEmpty) {
      return CoachAdvice(
        message: attempt.text!,
        fromAi: true,
        sourceLabel: 'Gemini IA',
        modelUsed: attempt.modelUsed,
        suggestedSwaps: offlineFallback.suggestedSwaps,
      );
    }

    return CoachAdvice(
      message: offlineFallback.message,
      fromAi: false,
      sourceLabel: 'Motor Offline',
      statusNote: '${attempt.coachStatusNote} · respaldo offline activo.',
      suggestedSwaps: offlineFallback.suggestedSwaps,
    );
  }

  List<String> _buildOrderedCandidates({
    required List<GeminiModelInfo> discovered,
    String? preferredModel,
  }) {
    final ordered = <String>[];
    final seen = <String>{};

    void addCandidate(String? raw) {
      if (raw == null) {
        return;
      }
      final normalized = normalizeModelName(raw);
      if (normalized.isNotEmpty && seen.add(normalized)) {
        ordered.add(normalized);
      }
    }

    final normalizedPreferred =
        preferredModel != null ? normalizeModelName(preferredModel) : null;
    final discoveredIds = discovered.map((m) => m.id).toSet();

    // Si hay lista dinámica y el modelo preferido existe en ella (o si aún no
    // hubo lista dinámica), colócalo primero.
    if (normalizedPreferred != null &&
        normalizedPreferred.isNotEmpty &&
        (discoveredIds.isEmpty || discoveredIds.contains(normalizedPreferred))) {
      addCandidate(normalizedPreferred);
    }

    // Prioriza el primer modelo `flash` descubierto dinámicamente y luego el resto.
    final preferredFlash = pickPreferredFlashModel(discovered);
    addCandidate(preferredFlash?.id);

    for (final model in discovered) {
      addCandidate(model.id);
    }

    if (ordered.isEmpty) {
      addCandidate(normalizedPreferred);
      addCandidate(fallbackDynamicAlias);
    }

    return ordered;
  }

  Future<_GeminiRequestOutcome> _executeWithModelFallback({
    required String apiKey,
    required List<String> candidates,
    required String prompt,
    required int maxOutputTokens,
    required double temperature,
    required Duration requestTimeout,
  }) async {
    _GeminiRequestOutcome? lastOutcome;

    for (final candidate in candidates) {
      final outcome = await _postGenerateContent(
        model: candidate,
        apiKey: apiKey,
        prompt: prompt,
        maxOutputTokens: maxOutputTokens,
        temperature: temperature,
        requestTimeout: requestTimeout,
      );

      if (outcome.succeeded) {
        return outcome;
      }

      lastOutcome = outcome;

      // Ante errores de llave/permisos no tiene sentido reintentar otro modelo.
      if (outcome.statusCode == 400 ||
          outcome.statusCode == 401 ||
          outcome.statusCode == 403) {
        return outcome;
      }

      // Reintenta automáticamente con el siguiente modelo compatible si el
      // actual devolvió 503 (alta demanda), 429 (cuota), 404 o timeout.
      final shouldRetryNextModel =
          outcome.isTimeout ||
          outcome.statusCode == 503 ||
          outcome.statusCode == 429 ||
          outcome.statusCode == 404;

      if (!shouldRetryNextModel) {
        return outcome;
      }
    }

    return lastOutcome ??
        const _GeminiRequestOutcome(
          succeeded: false,
          modelUsed: '',
          detailedReason: 'No hay modelos Gemini compatibles disponibles.',
          coachStatusNote: 'Sin modelos Gemini compatibles',
        );
  }

  Future<_GeminiRequestOutcome> _postGenerateContent({
    required String model,
    required String apiKey,
    required String prompt,
    required int maxOutputTokens,
    required double temperature,
    required Duration requestTimeout,
  }) async {
    final cleanModel = normalizeModelName(model);
    final uri = buildGenerateContentUri(cleanModel);

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey.trim(),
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
                'temperature': temperature,
                'maxOutputTokens': maxOutputTokens,
              },
            }),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final text = _extractResponseText(response.body);
        if (text != null && text.isNotEmpty) {
          return _GeminiRequestOutcome(
            succeeded: true,
            modelUsed: cleanModel,
            statusCode: 200,
            text: text,
            detailedReason: 'OK',
            coachStatusNote: 'OK',
          );
        }
        return _GeminiRequestOutcome(
          succeeded: false,
          modelUsed: cleanModel,
          statusCode: 200,
          detailedReason: 'Respuesta vacía del modelo $cleanModel.',
          coachStatusNote: 'Respuesta vacía de Gemini',
        );
      }

      final apiErrorMessage = _extractApiErrorMessage(response.body);
      final formatted = _formatHttpError(
        statusCode: response.statusCode,
        model: cleanModel,
        apiMessage: apiErrorMessage,
      );
      return _GeminiRequestOutcome(
        succeeded: false,
        modelUsed: cleanModel,
        statusCode: response.statusCode,
        detailedReason: formatted.detailed,
        coachStatusNote: formatted.short,
      );
    } on TimeoutException {
      return _GeminiRequestOutcome(
        succeeded: false,
        modelUsed: cleanModel,
        isTimeout: true,
        detailedReason:
            'Tiempo de espera agotado (${requestTimeout.inSeconds}s) con $cleanModel.',
        coachStatusNote: 'Tiempo de espera agotado',
      );
    } catch (error) {
      return _GeminiRequestOutcome(
        succeeded: false,
        modelUsed: cleanModel,
        detailedReason: 'Sin conexión a internet ($error).',
        coachStatusNote: 'Sin conexión a internet',
      );
    }
  }

  List<GeminiModelInfo> _parseCompatibleModels(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return const <GeminiModelInfo>[];
      }
      final rawModels = decoded['models'];
      if (rawModels is! List<dynamic>) {
        return const <GeminiModelInfo>[];
      }

      const excludedKeywords = <String>[
        'embedding',
        'imagen',
        'veo',
        'tts',
        'audio',
        'image',
        'video',
        'aqa',
        'lyria',
        'robotics',
        'computer-use',
      ];

      final parsed = <GeminiModelInfo>[];
      final seenIds = <String>{};

      for (final item in rawModels) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final rawName = item['name'];
        final methods = item['supportedGenerationMethods'];
        if (rawName is! String || methods is! List<dynamic>) {
          continue;
        }
        if (!methods.contains('generateContent')) {
          continue;
        }

        final id = normalizeModelName(rawName);
        if (id.isEmpty || !seenIds.add(id)) {
          continue;
        }

        final lower = id.toLowerCase();
        if (!lower.contains('gemini')) {
          continue;
        }
        if (excludedKeywords.any(lower.contains)) {
          continue;
        }

        final rawDisplay = item['displayName'];
        final displayName =
            rawDisplay is String && rawDisplay.trim().isNotEmpty
                ? rawDisplay.trim()
                : id;

        parsed.add(GeminiModelInfo(id: id, displayName: displayName));
      }

      parsed.sort((a, b) => _modelPriority(b).compareTo(_modelPriority(a)));
      return List<GeminiModelInfo>.unmodifiable(parsed);
    } catch (_) {
      return const <GeminiModelInfo>[];
    }
  }

  /// Prioriza modelos de la familia `flash` (estables/latest primero, luego lite,
  /// luego pro) para auto-seleccionar un modelo rápido y vigente.
  int _modelPriority(GeminiModelInfo model) {
    final lower = model.id.toLowerCase();
    var score = 0;
    if (lower.contains('flash')) {
      score += 1000;
    }
    if (lower.contains('flash-lite') || lower.contains('lite')) {
      score -= 100; // Prefer standard flash first, then flash-lite as fast fallback.
    }
    if (lower.contains('latest')) {
      score += 60;
    }
    if (lower.contains('preview') || lower.contains('exp')) {
      score -= 40;
    }

    final versionMatch = RegExp(r'gemini-(\d+)(?:\.(\d+))?').firstMatch(lower);
    if (versionMatch != null) {
      final major = int.tryParse(versionMatch.group(1) ?? '') ?? 0;
      final minor = int.tryParse(versionMatch.group(2) ?? '') ?? 0;
      score += major * 20 + minor * 2;
    }
    return score;
  }

  ({String short, String detailed}) _formatHttpError({
    required int statusCode,
    required String model,
    String? apiMessage,
  }) {
    final suffix =
        apiMessage != null && apiMessage.isNotEmpty ? ' ($apiMessage)' : '';
    return switch (statusCode) {
      400 || 401 || 403 => (
        short: 'API Key inválida o sin permisos (HTTP $statusCode)',
        detailed: 'API Key inválida o sin permisos$suffix',
      ),
      404 => (
        short: 'Modelo o endpoint no encontrado (HTTP 404 · $model)',
        detailed: 'Modelo "$model" o endpoint no encontrado$suffix',
      ),
      429 => (
        short: 'Límite de cuota alcanzado en Gemini (HTTP 429)',
        detailed: 'Límite de cuota o tasa alcanzado$suffix',
      ),
      503 => (
        short: 'Gemini con alta demanda temporal (HTTP 503)',
        detailed: 'Servidor temporalmente sobrecargado$suffix',
      ),
      _ => (
        short: 'Gemini no disponible (HTTP $statusCode)',
        detailed: apiMessage != null && apiMessage.isNotEmpty
            ? apiMessage
            : 'Error inesperado del servidor Gemini.',
      ),
    };
  }

  String? _extractApiErrorMessage(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final error = decoded['error'];
      if (error is Map<String, dynamic>) {
        final msg = error['message'];
        if (msg is String && msg.trim().isNotEmpty) {
          return msg.trim();
        }
        final status = error['status'];
        if (status is String && status.trim().isNotEmpty) {
          return status.trim();
        }
      } else if (error is String && error.trim().isNotEmpty) {
        return error.trim();
      }
      return null;
    } catch (_) {
      return null;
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

class _GeminiRequestOutcome {
  const _GeminiRequestOutcome({
    required this.succeeded,
    required this.modelUsed,
    required this.detailedReason,
    required this.coachStatusNote,
    this.statusCode,
    this.text,
    this.isTimeout = false,
  });

  final bool succeeded;
  final String modelUsed;
  final int? statusCode;
  final String? text;
  final bool isTimeout;
  final String detailedReason;
  final String coachStatusNote;
}
