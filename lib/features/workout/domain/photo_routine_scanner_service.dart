import 'dart:math' as math;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'cardio_session.dart';
import 'exercise.dart';
import 'exercise_adaptation_service.dart';
import 'routine.dart';

/// Función inyectable para extraer texto OCR desde un archivo de imagen.
typedef OcrTextExtractor = Future<String> Function(String imagePath);

/// Ejercicio detectado en el texto escaneado y mapeado al catálogo de FormLab.
class ScannedExerciseMatch {
  const ScannedExerciseMatch({
    required this.detectedLabel,
    required this.exercise,
    required this.targetSets,
    required this.targetReps,
    required this.defaultWeightKg,
    required this.confidence,
    this.adjustedForJointSafety = false,
  });

  final String detectedLabel;
  final Exercise exercise;
  final int targetSets;
  final String targetReps;
  final double defaultWeightKg;
  final double confidence;
  final bool adjustedForJointSafety;
}

/// Equipo de cardio detectado en un cartel o lista (separado del módulo de fuerza).
class ScannedCardioSuggestion {
  const ScannedCardioSuggestion({
    required this.detectedLabel,
    required this.cardioType,
    required this.suggestedMinutes,
  });

  final String detectedLabel;
  final CardioType cardioType;
  final int suggestedMinutes;
}

/// Resultado estructurado del análisis OCR + mapeo offline.
class PhotoScanResult {
  const PhotoScanResult({
    required this.rawText,
    required this.detectedEnvironment,
    required this.exerciseMatches,
    required this.cardioSuggestions,
    required this.unmatchedSegments,
  });

  final String rawText;
  final ExerciseEnvironment detectedEnvironment;
  final List<ScannedExerciseMatch> exerciseMatches;
  final List<ScannedCardioSuggestion> cardioSuggestions;
  final List<String> unmatchedSegments;

  bool get hasAnyDetection =>
      exerciseMatches.isNotEmpty || cardioSuggestions.isNotEmpty;
}

/// Servicio 100% offline para OCR de fotos (`google_mlkit_text_recognition`) y
/// mapeo inteligente de carteles de parques biosaludables, máquinas o rutinas
/// escritas hacia ejercicios reales de FormLab y sugerencias de Cardio.
class PhotoRoutineScannerService {
  PhotoRoutineScannerService({
    OcrTextExtractor? textExtractor,
    this.adaptationService = const ExerciseAdaptationService(),
  }) : _textExtractor = textExtractor ?? _defaultMlKitExtractor;

  final OcrTextExtractor _textExtractor;
  final ExerciseAdaptationService adaptationService;

  static Future<String> _defaultMlKitExtractor(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return recognized.text;
    } finally {
      await recognizer.close();
    }
  }

  /// Extrae texto OCR offline de [imagePath] y lo mapea al catálogo local.
  Future<PhotoScanResult> scanImageFile({
    required String imagePath,
    required List<Exercise> catalog,
    bool jointSafeMode = false,
  }) async {
    final extractedText = await _textExtractor(imagePath);
    return matchTextToRoutine(
      rawText: extractedText,
      catalog: catalog,
      jointSafeMode: jointSafeMode,
    );
  }

  /// Motor puro en Dart: analiza texto (OCR o pegado manualmente), detecta el
  /// entorno, separa equipos de cardio y mapea ejercicios respetando [jointSafeMode].
  PhotoScanResult matchTextToRoutine({
    required String rawText,
    required List<Exercise> catalog,
    bool jointSafeMode = false,
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const PhotoScanResult(
        rawText: '',
        detectedEnvironment: ExerciseEnvironment.gym,
        exerciseMatches: <ScannedExerciseMatch>[],
        cardioSuggestions: <ScannedCardioSuggestion>[],
        unmatchedSegments: <String>[],
      );
    }

    final normalizedFull = _normalize(trimmed);
    final environment = _detectEnvironment(normalizedFull);
    final segments = _splitSegments(trimmed);
    final exerciseById = <String, Exercise>{
      for (final ex in catalog) ex.id: ex,
    };

    final matchedExercises = <ScannedExerciseMatch>[];
    final matchedExerciseIds = <String>{};
    final cardioSuggestions = <ScannedCardioSuggestion>[];
    final matchedCardioTypes = <CardioType>{};
    final unmatched = <String>[];

    for (final rawSegment in segments) {
      final cleanedLabel = _stripLeadingMarkers(rawSegment);
      if (cleanedLabel.length < 2) {
        continue;
      }
      final normSegment = _normalize(cleanedLabel);
      if (normSegment.isEmpty) {
        continue;
      }

      // 1. Detecta equipos de cardio primero (elíptica, marcha, caminadora, bici).
      final cardioType = _matchCardioType(normSegment);
      if (cardioType != null) {
        if (matchedCardioTypes.add(cardioType)) {
          final parsedMinutes = _extractMinutes(normSegment) ?? 20;
          cardioSuggestions.add(
            ScannedCardioSuggestion(
              detectedLabel: cleanedLabel,
              cardioType: cardioType,
              suggestedMinutes: parsedMinutes,
            ),
          );
        }
        continue;
      }

      // 2. Intenta mapeo por diccionario de sinónimos ES/EN + entorno.
      final prescription = _extractInlinePrescription(normSegment);
      final candidate = _matchExercise(
        normSegment: normSegment,
        environment: environment,
        catalog: catalog,
        exerciseById: exerciseById,
        alreadyUsedIds: matchedExerciseIds,
      );

      if (candidate == null) {
        unmatched.add(cleanedLabel);
        continue;
      }

      var resolvedExercise = candidate.$1;
      var adjustedForJointSafety = false;

      // 3. Respeta protección articular / bajo impacto (evita alta carga en rodillas).
      if (jointSafeMode && resolvedExercise.hasHighKneeLoad) {
        final safeSwap = _pickJointSafeAlternative(
          original: resolvedExercise,
          catalog: catalog,
          environment: environment,
          alreadyUsedIds: matchedExerciseIds,
        );
        if (safeSwap != null) {
          resolvedExercise = safeSwap;
          adjustedForJointSafety = true;
        }
      }

      if (!matchedExerciseIds.add(resolvedExercise.id)) {
        continue;
      }

      final isBodyweightContext =
          environment == ExerciseEnvironment.park ||
          environment == ExerciseEnvironment.pool ||
          resolvedExercise.equipment == EquipmentType.bodyweight ||
          resolvedExercise.equipment == EquipmentType.band;

      matchedExercises.add(
        ScannedExerciseMatch(
          detectedLabel: cleanedLabel,
          exercise: resolvedExercise,
          targetSets: prescription.$1 ?? 3,
          targetReps:
              prescription.$2 ?? (isBodyweightContext ? '12-15' : '8-12'),
          defaultWeightKg: isBodyweightContext ? 0.0 : 20.0,
          confidence: candidate.$2,
          adjustedForJointSafety: adjustedForJointSafety,
        ),
      );
    }

    return PhotoScanResult(
      rawText: trimmed,
      detectedEnvironment: environment,
      exerciseMatches: List<ScannedExerciseMatch>.unmodifiable(
        matchedExercises,
      ),
      cardioSuggestions: List<ScannedCardioSuggestion>.unmodifiable(
        cardioSuggestions,
      ),
      unmatchedSegments: List<String>.unmodifiable(unmatched),
    );
  }

  /// Construye una entidad [Routine] lista para guardar en SQLite.
  Routine buildRoutineFromSelection({
    required String name,
    required ExerciseEnvironment environment,
    required List<ScannedExerciseMatch> selectedItems,
    DateTime? now,
  }) {
    final dayName = switch (environment) {
      ExerciseEnvironment.park => 'Circuito Parque',
      ExerciseEnvironment.pool => 'Sesión Piscina',
      ExerciseEnvironment.home => 'Rutina en Casa',
      ExerciseEnvironment.gym => 'Sesión Escaneada',
    };

    final exercises = <RoutineExercise>[];
    for (var i = 0; i < selectedItems.length; i++) {
      final item = selectedItems[i];
      final repRange = RoutineExercise.parseRepRange(item.targetReps);
      exercises.add(
        RoutineExercise(
          dayIndex: 1,
          dayName: dayName,
          exerciseId: item.exercise.id,
          orderIndex: i,
          targetSets: item.targetSets,
          targetReps: item.targetReps,
          targetRepMin: repRange.$1,
          targetRepMax: repRange.$2,
          weightIncrementKg: RoutineExercise.defaultWeightIncrementFor(
            item.exercise,
          ),
          restSeconds: item.exercise.fatigueLevel == FatigueLevel.high
              ? 120
              : item.exercise.fatigueLevel == FatigueLevel.low
              ? 60
              : 90,
          exercise: item.exercise,
        ),
      );
    }

    return Routine(
      name: name.trim().isEmpty ? dayName : name.trim(),
      description:
          'Rutina creada desde escáner OCR (${environment.label}) con ${exercises.length} ejercicios.',
      goal: RoutineGoal.recomposition,
      daysPerWeek: 3,
      estimatedMinutes: (exercises.length * 8).clamp(25, 75),
      isGenerated: true,
      createdAt: now ?? DateTime.now(),
      days: <RoutineDay>[
        RoutineDay(
          dayIndex: 1,
          dayName: dayName,
          exercises: List<RoutineExercise>.unmodifiable(exercises),
        ),
      ],
    );
  }

  ExerciseEnvironment _detectEnvironment(String normalizedText) {
    const poolKeywords = <String>[
      'piscina',
      'alberca',
      'pool',
      'aqua',
      'natacion',
      'swim',
      'crol',
      'aquajogging',
    ];
    for (final kw in poolKeywords) {
      if (normalizedText.contains(kw)) {
        return ExerciseEnvironment.pool;
      }
    }

    const parkKeywords = <String>[
      'parque',
      'biosaludable',
      'calistenia',
      'potro',
      'marcha',
      'patines',
      'volante',
      'timon',
      'outdoor',
      'park',
      'barras',
    ];
    var parkScore = 0;
    for (final kw in parkKeywords) {
      if (normalizedText.contains(kw)) {
        parkScore++;
      }
    }
    if (parkScore >= 2 ||
        normalizedText.contains('parque') ||
        normalizedText.contains('biosaludable') ||
        normalizedText.contains('potro')) {
      return ExerciseEnvironment.park;
    }

    const homeKeywords = <String>['casa', 'home', 'en casa', 'banda elastica'];
    for (final kw in homeKeywords) {
      if (normalizedText.contains(kw)) {
        return ExerciseEnvironment.home;
      }
    }

    return ExerciseEnvironment.gym;
  }

  List<String> _splitSegments(String rawText) {
    return rawText
        .split(RegExp(r'[\n\r,;|•·]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  String _stripLeadingMarkers(String segment) {
    return segment.replaceFirst(RegExp(r'^[\-\*\d\.\)\s]+'), '').trim();
  }

  CardioType? _matchCardioType(String normSegment) {
    if (normSegment.contains('eliptica') ||
        normSegment.contains('elliptical') ||
        normSegment.contains('esqui') ||
        normSegment.contains('patines')) {
      return CardioType.elliptical;
    }
    if (normSegment.contains('caminadora') ||
        normSegment.contains('treadmill') ||
        normSegment.contains('cinta de correr') ||
        normSegment.contains('correr')) {
      return CardioType.treadmill;
    }
    if (normSegment.contains('bicicleta') ||
        normSegment.contains('bici') ||
        normSegment.contains('bike') ||
        normSegment.contains('spinning') ||
        normSegment.contains('ciclo')) {
      return CardioType.bike;
    }
    if ((normSegment.contains('marcha') ||
            normSegment.contains('caminata') ||
            normSegment.contains('walk') ||
            normSegment.contains('paseo')) &&
        !normSegment.contains('aqua') &&
        !normSegment.contains('piscina') &&
        !normSegment.contains('pool')) {
      return CardioType.walk;
    }
    return null;
  }

  int? _extractMinutes(String normSegment) {
    final match = RegExp(r'(\d+)\s*(min|m\b)').firstMatch(normSegment);
    if (match == null) {
      return null;
    }
    return int.tryParse(match.group(1)!)?.clamp(5, 180);
  }

  (int?, String?) _extractInlinePrescription(String normSegment) {
    final match = RegExp(r'(\d+)\s*[x×]\s*(\d+(?:\s*-\s*\d+)?)')
        .firstMatch(normSegment);
    if (match == null) {
      return (null, null);
    }
    final sets = int.tryParse(match.group(1)!)?.clamp(1, 10);
    final reps = match.group(2)!.replaceAll(' ', '');
    return (sets, reps);
  }

  (Exercise, double)? _matchExercise({
    required String normSegment,
    required ExerciseEnvironment environment,
    required List<Exercise> catalog,
    required Map<String, Exercise> exerciseById,
    required Set<String> alreadyUsedIds,
  }) {
    // 1. Reglas de sinónimos ES/EN (parque biosaludable, gym, casa y piscina).
    for (final rule in _synonymRules) {
      final matchedKeyword = rule.keywords.any(
        (kw) => normSegment.contains(kw),
      );
      if (!matchedKeyword) {
        continue;
      }
      final preferredList =
          environment == ExerciseEnvironment.pool &&
              rule.poolExerciseIds.isNotEmpty
          ? rule.poolExerciseIds
          : environment == ExerciseEnvironment.park &&
                rule.parkExerciseIds.isNotEmpty
          ? rule.parkExerciseIds
          : rule.exerciseIds;

      for (final id in preferredList) {
        final ex = exerciseById[id];
        if (ex != null && !alreadyUsedIds.contains(ex.id)) {
          return (ex, 0.92);
        }
      }
      for (final id in rule.exerciseIds) {
        final ex = exerciseById[id];
        if (ex != null && !alreadyUsedIds.contains(ex.id)) {
          return (ex, 0.88);
        }
      }
    }

    // 2. Fallback por similitud léxica/tokens contra nombre ES y EN del catálogo.
    Exercise? bestExercise;
    var bestScore = 0.0;
    final cleanQuery = normSegment
        .replaceAll(RegExp(r'\d+\s*[x×]\s*\d+(-\d+)?'), '')
        .trim();
    if (cleanQuery.length < 3) {
      return null;
    }

    for (final ex in catalog) {
      if (alreadyUsedIds.contains(ex.id)) {
        continue;
      }
      final scoreEs = _textSimilarity(cleanQuery, _normalize(ex.name));
      final scoreEn = ex.nameEn != null
          ? _textSimilarity(cleanQuery, _normalize(ex.nameEn!))
          : 0.0;
      var score = math.max(scoreEs, scoreEn);
      if (ex.environment == environment) {
        score += 0.08;
      }
      if (score > bestScore) {
        bestScore = score;
        bestExercise = ex;
      }
    }

    if (bestExercise != null && bestScore >= 0.45) {
      return (bestExercise, bestScore.clamp(0.0, 1.0));
    }
    return null;
  }

  Exercise? _pickJointSafeAlternative({
    required Exercise original,
    required List<Exercise> catalog,
    required ExerciseEnvironment environment,
    required Set<String> alreadyUsedIds,
  }) {
    final poolScoped = environment == ExerciseEnvironment.pool
        ? catalog
              .where((e) => e.environment == ExerciseEnvironment.pool)
              .toList(growable: false)
        : catalog;

    final swaps = adaptationService.findSwapAlternatives(
      current: original,
      catalog: poolScoped.isNotEmpty ? poolScoped : catalog,
      reason: SwapReason.kneeFriendly,
      excludeExerciseIds: alreadyUsedIds,
      jointSafeMode: true,
    );
    if (swaps.isNotEmpty) {
      return swaps.first.exercise;
    }
    return null;
  }

  double _textSimilarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) {
      return 0.0;
    }
    if (b.contains(a) || a.contains(b)) {
      final ratio = math.min(a.length, b.length) / math.max(a.length, b.length);
      return 0.65 + 0.35 * ratio;
    }

    final tokensA = a
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 3)
        .toSet();
    final tokensB = b
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 3)
        .toSet();
    if (tokensA.isEmpty || tokensB.isEmpty) {
      return 0.0;
    }

    var hits = 0;
    for (final ta in tokensA) {
      if (tokensB.any((tb) => tb.contains(ta) || ta.contains(tb))) {
        hits++;
      }
    }
    return hits / math.max(tokensA.length, tokensB.length);
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }

  static const List<_SynonymRule> _synonymRules = <_SynonymRule>[
    // Piscina / acuáticos
    _SynonymRule(
      keywords: <String>[
        'aqua walking',
        'caminata en piscina',
        'caminata rapida en piscina',
      ],
      exerciseIds: <String>['pool_aqua_walking'],
    ),
    _SynonymRule(
      keywords: <String>['aquajogging', 'aqua jogging', 'trote en agua'],
      exerciseIds: <String>['pool_aqua_jogging'],
    ),
    _SynonymRule(
      keywords: <String>['patada', 'flutter kick', 'tabla'],
      exerciseIds: <String>['pool_flutter_kick_board'],
    ),
    _SynonymRule(
      keywords: <String>['natacion', 'swim', 'crol', 'espalda en agua'],
      exerciseIds: <String>['pool_easy_swim_recovery'],
    ),
    // Parque biosaludable + calistenia + gym
    _SynonymRule(
      keywords: <String>['potro', 'caballo', 'remo', 'row'],
      exerciseIds: <String>[
        'seated_cable_row',
        'chest_supported_machine_row',
        'barbell_bent_over_row',
      ],
      parkExerciseIds: <String>[
        'chest_supported_machine_row',
        'seated_cable_row',
      ],
    ),
    _SynonymRule(
      keywords: <String>[
        'barras',
        'dominadas',
        'pull up',
        'pullup',
        'jalon',
        'pulldown',
      ],
      exerciseIds: <String>['pull_up', 'lat_pulldown'],
      parkExerciseIds: <String>['pull_up'],
      poolExerciseIds: <String>['pool_easy_swim_recovery'],
    ),
    _SynonymRule(
      keywords: <String>['sentadilla', 'squat'],
      exerciseIds: <String>[
        'barbell_back_squat',
        'goblet_squat',
        'leg_press_45',
      ],
      parkExerciseIds: <String>['goblet_squat', 'leg_press_45'],
      poolExerciseIds: <String>['pool_aqua_walking'],
    ),
    _SynonymRule(
      keywords: <String>[
        'piernas',
        'prensa',
        'leg press',
        'legs',
        'cuadriceps',
        'quads',
      ],
      exerciseIds: <String>['leg_press_45', 'leg_extension', 'goblet_squat'],
      parkExerciseIds: <String>['leg_press_45', 'goblet_squat'],
      poolExerciseIds: <String>['pool_aqua_walking', 'pool_flutter_kick_board'],
    ),
    _SynonymRule(
      keywords: <String>[
        'press banca',
        'bench press',
        'pecho',
        'chest',
        'flexiones',
        'push up',
        'pushup',
        'fondos',
      ],
      exerciseIds: <String>[
        'barbell_bench_press',
        'machine_chest_press',
        'bodyweight_push_up',
      ],
      parkExerciseIds: <String>['bodyweight_push_up', 'machine_chest_press'],
      poolExerciseIds: <String>['pool_water_chest_press_fly'],
    ),
    _SynonymRule(
      keywords: <String>['brazos', 'arms', 'volante', 'timon'],
      exerciseIds: <String>[
        'bodyweight_push_up',
        'alternating_dumbbell_curl',
        'cable_rope_triceps_pushdown',
      ],
      parkExerciseIds: <String>['bodyweight_push_up', 'band_pull_apart'],
      poolExerciseIds: <String>['pool_water_chest_press_fly'],
    ),
    _SynonymRule(
      keywords: <String>[
        'peso muerto',
        'deadlift',
        'rdl',
        'femoral',
        'isquio',
        'gluteo',
        'hip thrust',
        'cadera',
      ],
      exerciseIds: <String>[
        'barbell_romanian_deadlift',
        'barbell_hip_thrust',
        'lying_leg_curl',
        'banded_glute_bridge',
      ],
      parkExerciseIds: <String>['banded_glute_bridge', 'lying_leg_curl'],
      poolExerciseIds: <String>['pool_aqua_jogging'],
    ),
    _SynonymRule(
      keywords: <String>[
        'hombro',
        'shoulder',
        'militar',
        'overhead',
        'elevaciones laterales',
        'lateral raise',
        'face pull',
      ],
      exerciseIds: <String>[
        'seated_dumbbell_shoulder_press',
        'dumbbell_lateral_raise',
        'cable_face_pull',
        'barbell_overhead_press',
      ],
      parkExerciseIds: <String>[
        'band_pull_apart',
        'seated_dumbbell_shoulder_press',
      ],
    ),
    _SynonymRule(
      keywords: <String>['biceps', 'curl'],
      exerciseIds: <String>[
        'alternating_dumbbell_curl',
        'dumbbell_hammer_curl',
        'cable_biceps_curl',
      ],
    ),
    _SynonymRule(
      keywords: <String>['triceps', 'frances', 'pushdown'],
      exerciseIds: <String>[
        'cable_rope_triceps_pushdown',
        'dumbbell_skull_crusher',
      ],
    ),
    _SynonymRule(
      keywords: <String>[
        'abdomen',
        'abdominales',
        'cintura',
        'plancha',
        'plank',
        'core',
        'pallof',
      ],
      exerciseIds: <String>['forearm_plank', 'cable_pallof_press'],
      parkExerciseIds: <String>['forearm_plank'],
      poolExerciseIds: <String>['pool_high_knees'],
    ),
  ];
}

class _SynonymRule {
  const _SynonymRule({
    required this.keywords,
    required this.exerciseIds,
    this.parkExerciseIds = const <String>[],
    this.poolExerciseIds = const <String>[],
  });

  final List<String> keywords;
  final List<String> exerciseIds;
  final List<String> parkExerciseIds;
  final List<String> poolExerciseIds;
}
