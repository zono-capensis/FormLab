import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/workout_session.dart';
import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../logging/app_logger.dart';
import '../units/weight_unit_formatter.dart';

/// Fuente externa detectada automáticamente por las cabeceras del CSV.
enum ExternalWorkoutSource {
  hevy('Hevy'),
  strong('Strong');

  const ExternalWorkoutSource(this.displayName);

  final String displayName;
}

/// Serie individual parseada desde el CSV antes de convertir a `kg` y mapear ID.
class ParsedExternalSet {
  const ParsedExternalSet({
    required this.sourceExerciseName,
    required this.setOrder,
    required this.rawRowIndex,
    required this.setType,
    required this.rawWeight,
    required this.reps,
    this.rpe,
    this.supersetGroupId,
    this.notes,
  });

  final String sourceExerciseName;
  final int setOrder;
  final int rawRowIndex;
  final WorkoutSetType setType;
  final double rawWeight;
  final int reps;
  final double? rpe;
  final String? supersetGroupId;
  final String? notes;
}

/// Sesión agrupada (fecha + nombre de entrenamiento) con series ordenadas.
class ParsedExternalSession {
  const ParsedExternalSession({
    required this.workoutTitle,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.notes,
    required this.sets,
  });

  final String workoutTitle;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? notes;
  final List<ParsedExternalSet> sets;
}

/// Estado de emparejamiento entre un nombre de ejercicio del CSV y FormLab.
class ExternalExerciseMapping {
  const ExternalExerciseMapping({
    required this.sourceName,
    this.matchedExercise,
    this.createAsCustom = false,
    required this.occurrencesCount,
    this.autoMatched = false,
  });

  final String sourceName;
  final Exercise? matchedExercise;
  final bool createAsCustom;
  final int occurrencesCount;
  final bool autoMatched;

  bool get isLinked => matchedExercise != null && !createAsCustom;

  ExternalExerciseMapping linkTo(Exercise exercise) {
    return ExternalExerciseMapping(
      sourceName: sourceName,
      matchedExercise: exercise,
      createAsCustom: false,
      occurrencesCount: occurrencesCount,
      autoMatched: false,
    );
  }

  ExternalExerciseMapping markAsCustom() {
    return ExternalExerciseMapping(
      sourceName: sourceName,
      matchedExercise: null,
      createAsCustom: true,
      occurrencesCount: occurrencesCount,
      autoMatched: false,
    );
  }
}

/// Vista previa estructurada lista para confirmar y ajustar mapeos/unidad.
class ExternalImportPreview {
  const ExternalImportPreview({
    required this.source,
    required this.detectedWeightUnit,
    required this.unitDetectedFromHeader,
    required this.sessions,
    required this.exerciseMappings,
  });

  final ExternalWorkoutSource source;
  final WeightUnit detectedWeightUnit;
  final bool unitDetectedFromHeader;
  final List<ParsedExternalSession> sessions;
  final List<ExternalExerciseMapping> exerciseMappings;

  int get totalSets =>
      sessions.fold<int>(0, (sum, session) => sum + session.sets.length);

  int get matchedExercisesCount =>
      exerciseMappings.where((m) => m.isLinked).length;

  int get newCustomExercisesCount =>
      exerciseMappings.where((m) => m.createAsCustom).length;

  DateTime? get earliestDate => sessions.isEmpty
      ? null
      : sessions
            .map((s) => s.startedAt)
            .reduce((a, b) => a.isBefore(b) ? a : b);

  DateTime? get latestDate => sessions.isEmpty
      ? null
      : sessions.map((s) => s.startedAt).reduce((a, b) => a.isAfter(b) ? a : b);
}

/// Resultado final tras ejecutar la importación transaccional en SQLite.
class ExternalImportResult {
  const ExternalImportResult({
    required this.source,
    required this.sessionsImported,
    required this.sessionsSkippedDuplicates,
    required this.setsImported,
    required this.customExercisesCreated,
  });

  final ExternalWorkoutSource source;
  final int sessionsImported;
  final int sessionsSkippedDuplicates;
  final int setsImported;
  final int customExercisesCreated;
}

class _BackgroundParseRequest {
  const _BackgroundParseRequest({
    required this.rawCsv,
    required this.catalogMaps,
    required this.defaultUnitValue,
  });

  final String rawCsv;
  final List<Map<String, Object?>> catalogMaps;
  final String defaultUnitValue;
}

ExternalImportPreview? _parseCsvIsolateEntry(_BackgroundParseRequest request) {
  final catalog = request.catalogMaps
      .map(Exercise.fromMap)
      .toList(growable: false);
  return ExternalWorkoutImporter.parseCsvContent(
    request.rawCsv,
    catalog: catalog,
    defaultWeightUnit: WeightUnit.fromStorage(request.defaultUnitValue),
  );
}

/// Importador offline de historiales de entrenamiento CSV desde **Hevy** y **Strong**.
///
/// Características clave:
/// - Detección automática de formato (`Hevy` / `Strong`) y unidad (`kg` / `lb`).
/// - Agrupación por sesión y ordenación estricta de series.
/// - Emparejamiento normalizado contra el catálogo local + creación opcional de
///   ejercicios personalizados (`isCustom = true`).
/// - Inserción atómica dentro de una única transacción SQLite con prevención
///   de sesiones duplicadas.
class ExternalWorkoutImporter {
  ExternalWorkoutImporter({AppDatabase? database, this.csvFileContentPicker})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  final Future<String?> Function()? csvFileContentPicker;

  /// Abre el selector nativo para elegir un archivo `.csv` de Hevy o Strong.
  Future<String?> pickCsvFileContent() async {
    final picker = csvFileContentPicker;
    if (picker != null) {
      return picker();
    }
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['csv', 'txt'],
      );
      if (file == null) {
        return null;
      }
      return await file.xFile.readAsString();
    } catch (e, st) {
      logAppError('ExternalWorkoutImporter.pickCsvFileContent', e, st);
      return null;
    }
  }

  /// Parsea el CSV en segundo plano (`compute`) para no congelar la interfaz
  /// con historiales extensos de varios años.
  Future<ExternalImportPreview?> parseCsvInBackground(
    String rawCsv, {
    List<Exercise>? catalog,
    WeightUnit defaultWeightUnit = WeightUnit.kg,
  }) async {
    final resolvedCatalog = catalog ?? await _database.getExercises();
    final request = _BackgroundParseRequest(
      rawCsv: rawCsv,
      catalogMaps: resolvedCatalog
          .map((e) => e.toMap())
          .toList(growable: false),
      defaultUnitValue: defaultWeightUnit.storageValue,
    );
    try {
      return await compute(_parseCsvIsolateEntry, request);
    } catch (e, st) {
      logAppError('ExternalWorkoutImporter.parseCsvInBackground', e, st);
      return parseCsvContent(
        rawCsv,
        catalog: resolvedCatalog,
        defaultWeightUnit: defaultWeightUnit,
      );
    }
  }

  /// Inserta en una única transacción SQLite los ejercicios nuevos y las sesiones
  /// no duplicadas convertidas a `kg`.
  Future<ExternalImportResult> commitImport({
    required ExternalImportPreview preview,
    required Map<String, ExternalExerciseMapping> mappingsBySourceName,
    required WeightUnit weightUnit,
  }) async {
    return _database.runInTransaction((txn) async {
      final existingExerciseRows = await txn.query(
        DatabaseTables.exercises,
        columns: const <String>[DatabaseTables.exerciseId],
      );
      final existingExerciseIds = existingExerciseRows
          .map((row) => row[DatabaseTables.exerciseId] as String)
          .toSet();

      final resolvedExerciseIdBySource = <String, String>{};
      var customCreated = 0;

      for (final mapping in mappingsBySourceName.values) {
        if (mapping.isLinked && mapping.matchedExercise != null) {
          resolvedExerciseIdBySource[mapping.sourceName] =
              mapping.matchedExercise!.id;
          continue;
        }
        final customExercise = buildCustomExerciseFromImportName(
          mapping.sourceName,
        );
        if (!existingExerciseIds.contains(customExercise.id)) {
          await _database.upsertExerciseOn(txn, customExercise);
          existingExerciseIds.add(customExercise.id);
          customCreated++;
        }
        resolvedExerciseIdBySource[mapping.sourceName] = customExercise.id;
      }

      // Cargar sesiones existentes para evitar duplicados (fecha inicio + título).
      final existingSessionRows = await txn.query(
        DatabaseTables.workoutSessions,
        columns: const <String>[
          DatabaseTables.workoutSessionStartedAt,
          DatabaseTables.workoutSessionRoutineDayName,
        ],
      );
      final existingSessionKeys = existingSessionRows
          .map(
            (row) => _sessionDedupeKey(
              DateTime.parse(
                row[DatabaseTables.workoutSessionStartedAt] as String,
              ),
              row[DatabaseTables.workoutSessionRoutineDayName] as String,
            ),
          )
          .toSet();

      var sessionsImported = 0;
      var sessionsSkipped = 0;
      var setsImported = 0;

      for (final parsedSession in preview.sessions) {
        final dedupeKey = _sessionDedupeKey(
          parsedSession.startedAt,
          parsedSession.workoutTitle,
        );
        if (existingSessionKeys.contains(dedupeKey)) {
          sessionsSkipped++;
          continue;
        }

        final perExerciseCounter = <String, int>{};
        final workoutSets = <WorkoutSet>[];
        var effectiveVolumeKg = 0.0;

        for (final rawSet in parsedSession.sets) {
          final mappedId =
              resolvedExerciseIdBySource[rawSet.sourceExerciseName] ??
              buildCustomExerciseFromImportName(rawSet.sourceExerciseName).id;

          if (!existingExerciseIds.contains(mappedId)) {
            final fallbackCustom = buildCustomExerciseFromImportName(
              rawSet.sourceExerciseName,
            );
            await _database.upsertExerciseOn(txn, fallbackCustom);
            existingExerciseIds.add(fallbackCustom.id);
            customCreated++;
          }

          final nextSetNumber = (perExerciseCounter[mappedId] ?? 0) + 1;
          perExerciseCounter[mappedId] = nextSetNumber;

          final weightKg = WeightUnitFormatter.displayToKg(
            rawSet.rawWeight,
            weightUnit,
          );
          final set = WorkoutSet(
            exerciseId: mappedId,
            setNumber: nextSetNumber,
            weightKg: weightKg,
            reps: rawSet.reps,
            isCompleted: true,
            completedAt: parsedSession.endedAt,
            setType: rawSet.setType,
            supersetGroupId: rawSet.supersetGroupId,
            rpe: rawSet.rpe,
          );
          workoutSets.add(set);
          if (set.countsTowardEffectiveVolume) {
            effectiveVolumeKg += set.volume;
          }
        }

        if (workoutSets.isEmpty) {
          continue;
        }

        final estimatedCalories = ((parsedSession.durationSeconds / 60.0) * 5.2)
            .round()
            .clamp(40, 1500);

        final session = WorkoutSession(
          routineDayName: parsedSession.workoutTitle,
          startedAt: parsedSession.startedAt,
          endedAt: parsedSession.endedAt,
          durationSeconds: parsedSession.durationSeconds,
          totalVolume: double.parse(effectiveVolumeKg.toStringAsFixed(2)),
          estimatedCalories: estimatedCalories,
          notes: parsedSession.notes,
        );

        await _database.saveWorkoutSessionOn(txn, session, workoutSets);
        existingSessionKeys.add(dedupeKey);
        sessionsImported++;
        setsImported += workoutSets.length;
      }

      return ExternalImportResult(
        source: preview.source,
        sessionsImported: sessionsImported,
        sessionsSkippedDuplicates: sessionsSkipped,
        setsImported: setsImported,
        customExercisesCreated: customCreated,
      );
    });
  }

  /// Motor puro en Dart: detecta Hevy o Strong, agrupa sesiones, ordena series
  /// y sugiere emparejamientos contra [catalog].
  static ExternalImportPreview? parseCsvContent(
    String rawCsv, {
    required List<Exercise> catalog,
    WeightUnit defaultWeightUnit = WeightUnit.kg,
  }) {
    final cleaned = rawCsv.replaceFirst('\uFEFF', '').trim();
    if (cleaned.isEmpty) {
      return null;
    }

    final delimiter = _detectDelimiter(cleaned);
    final rows = _parseCsvTable(cleaned, delimiter: delimiter);
    if (rows.length < 2) {
      return null;
    }

    final headers = rows.first.map((h) => h.trim().toLowerCase()).toList();
    final headerIndex = <String, int>{
      for (var i = 0; i < headers.length; i++) headers[i]: i,
    };

    final source = _detectSource(headerIndex);
    if (source == null) {
      return null;
    }

    final (detectedUnit, fromHeader) = _detectWeightUnit(
      headerIndex,
      fallback: defaultWeightUnit,
    );

    final sessions = switch (source) {
      ExternalWorkoutSource.hevy => _parseHevyRows(rows.skip(1), headerIndex),
      ExternalWorkoutSource.strong => _parseStrongRows(
        rows.skip(1),
        headerIndex,
      ),
    };

    if (sessions.isEmpty) {
      return null;
    }

    final occurrenceCounts = <String, int>{};
    for (final session in sessions) {
      for (final set in session.sets) {
        occurrenceCounts[set.sourceExerciseName] =
            (occurrenceCounts[set.sourceExerciseName] ?? 0) + 1;
      }
    }

    final mappings = <ExternalExerciseMapping>[];
    for (final entry in occurrenceCounts.entries) {
      final matched = matchCatalogExercise(entry.key, catalog);
      mappings.add(
        ExternalExerciseMapping(
          sourceName: entry.key,
          matchedExercise: matched,
          createAsCustom: matched == null,
          occurrencesCount: entry.value,
          autoMatched: matched != null,
        ),
      );
    }

    // Ordenar: no emparejados primero para facilitar revisión manual.
    mappings.sort((a, b) {
      if (a.createAsCustom != b.createAsCustom) {
        return a.createAsCustom ? -1 : 1;
      }
      return b.occurrencesCount.compareTo(a.occurrencesCount);
    });

    return ExternalImportPreview(
      source: source,
      detectedWeightUnit: detectedUnit,
      unitDetectedFromHeader: fromHeader,
      sessions: List<ParsedExternalSession>.unmodifiable(sessions),
      exerciseMappings: List<ExternalExerciseMapping>.unmodifiable(mappings),
    );
  }

  /// Crea un ejercicio personalizado (`isCustom = true`) con músculo y equipo
  /// inferidos limpiamente desde el nombre importado.
  static Exercise buildCustomExerciseFromImportName(String rawName) {
    final trimmed = rawName.trim();
    final norm = _normalizeName(trimmed);
    final slug = norm
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id = 'custom_import_${slug.isEmpty ? 'exercise' : slug}';

    final equipment = _inferEquipment(norm);
    final muscle = _inferMuscleGroup(norm);
    final pattern = _inferMovementPattern(norm, muscle);

    return Exercise(
      id: id,
      name: trimmed,
      nameEn: trimmed,
      description: 'Ejercicio importado desde historial externo.',
      descriptionEn: 'Imported exercise from external workout history.',
      primaryMuscle: muscle,
      secondaryMuscles: const <String>[],
      movementPattern: pattern,
      equipment: equipment,
      fatigueLevel: FatigueLevel.medium,
      impactLevel: ImpactLevel.low,
      difficulty: ExerciseDifficulty.intermediate,
      environment: equipment == EquipmentType.bodyweight
          ? ExerciseEnvironment.home
          : ExerciseEnvironment.gym,
      jointFriendlyTags: const <String>[],
      postureCues: const <String>[
        'Mantén el tronco estable y controla el tempo en todo el recorrido.',
        'Respira de forma controlada y evita compensaciones bruscas.',
        'Usa un rango de movimiento completo y libre de dolor.',
      ],
      postureCuesEn: const <String>[
        'Keep your torso braced and control tempo throughout the range.',
        'Breathe steadily and avoid jerking the load.',
        'Move through a full, pain-free range of motion.',
      ],
      commonMistake: 'Usar demasiado impulso perdiendo control técnico.',
      commonMistakes: const <String>[
        'Usar demasiado impulso perdiendo control técnico.',
        'Acortar el recorrido con cargas excesivas.',
      ],
      commonMistakesEn: const <String>[
        'Using excessive momentum at the expense of control.',
        'Cutting range of motion short under heavy load.',
      ],
      isCustom: true,
    );
  }

  /// Empareja un nombre de ejercicio externo contra el catálogo local de FormLab
  /// usando normalización sin mayúsculas/acentos, alias comunes de Hevy/Strong
  /// y similitud de tokens.
  static Exercise? matchCatalogExercise(
    String externalName,
    List<Exercise> catalog,
  ) {
    final norm = _normalizeName(externalName);
    if (norm.isEmpty || catalog.isEmpty) {
      return null;
    }

    final byId = <String, Exercise>{for (final e in catalog) e.id: e};

    // 1. Coincidencia exacta normalizada con `name` o `nameEn`.
    for (final exercise in catalog) {
      if (_normalizeName(exercise.name) == norm) {
        return exercise;
      }
      if (exercise.nameEn != null && _normalizeName(exercise.nameEn!) == norm) {
        return exercise;
      }
    }

    // 2. Alias estándar de nombres típicos exportados por Hevy y Strong.
    final aliasId = _externalAliasMap[norm];
    if (aliasId != null && byId.containsKey(aliasId)) {
      return byId[aliasId];
    }

    // 3. Coincidencia por similitud léxica/tokens alta (>= 0.72) respetando equipo si se menciona.
    final hintedEquip = _detectExplicitEquipmentHint(norm);
    final strippedQuery = _stripEquipmentWords(norm);
    if (strippedQuery.length < 3) {
      return null;
    }

    Exercise? bestMatch;
    var bestScore = 0.0;
    for (final exercise in catalog) {
      final esScore = _tokenSimilarity(
        strippedQuery,
        _stripEquipmentWords(_normalizeName(exercise.name)),
      );
      final enScore = exercise.nameEn != null
          ? _tokenSimilarity(
              strippedQuery,
              _stripEquipmentWords(_normalizeName(exercise.nameEn!)),
            )
          : 0.0;
      var score = math.max(esScore, enScore);
      if (hintedEquip != null) {
        if (exercise.equipment == hintedEquip) {
          score += 0.12;
        } else {
          score -= 0.18;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestMatch = exercise;
      }
    }

    if (bestMatch != null && bestScore >= 0.74) {
      return bestMatch;
    }
    return null;
  }

  static ExternalWorkoutSource? _detectSource(Map<String, int> headers) {
    if (headers.containsKey('exercise_title') &&
        headers.containsKey('start_time')) {
      return ExternalWorkoutSource.hevy;
    }
    if (headers.containsKey('workout name') &&
        headers.containsKey('exercise name') &&
        headers.containsKey('date')) {
      return ExternalWorkoutSource.strong;
    }
    return null;
  }

  static (WeightUnit, bool) _detectWeightUnit(
    Map<String, int> headers, {
    required WeightUnit fallback,
  }) {
    for (final key in headers.keys) {
      if (key == 'weight_lbs' ||
          key == 'weight_lb' ||
          key == 'weight (lbs)' ||
          key == 'weight (lb)') {
        return (WeightUnit.lb, true);
      }
      if (key == 'weight_kg' || key == 'weight (kg)') {
        return (WeightUnit.kg, true);
      }
    }
    return (fallback, false);
  }

  static List<ParsedExternalSession> _parseHevyRows(
    Iterable<List<String>> rows,
    Map<String, int> idx,
  ) {
    final weightCol = idx['weight_kg'] ?? idx['weight_lbs'] ?? idx['weight_lb'];
    final groups = <String, _SessionAccumulator>{};
    var rowCounter = 0;

    for (final row in rows) {
      rowCounter++;
      final exerciseName = _cell(row, idx['exercise_title']);
      if (exerciseName.isEmpty) {
        continue;
      }
      final title = _cell(row, idx['title']);
      final workoutTitle = title.isEmpty ? 'Hevy Workout' : title;
      final startedAt = _parseDateTime(_cell(row, idx['start_time']));
      if (startedAt == null) {
        continue;
      }
      final endedAt = _parseDateTime(_cell(row, idx['end_time']));
      final description = _cell(row, idx['description']);
      final setIndexRaw = int.tryParse(_cell(row, idx['set_index'])) ?? 0;
      final setType = _parseSetType(_cell(row, idx['set_type']));
      final weight = _parseDouble(_cell(row, weightCol)) ?? 0.0;
      final reps = _parseInt(_cell(row, idx['reps'])) ?? 0;
      final rpe = _parseDouble(_cell(row, idx['rpe']));
      final supersetRaw = _cell(row, idx['superset_id']);
      final exerciseNotes = _cell(row, idx['exercise_notes']);

      if (reps <= 0 && weight <= 0) {
        continue;
      }

      final key = _sessionDedupeKey(startedAt, workoutTitle);
      final acc = groups.putIfAbsent(
        key,
        () => _SessionAccumulator(
          workoutTitle: workoutTitle,
          startedAt: startedAt,
          endedAt: endedAt,
          notes: description.isEmpty ? null : description,
        ),
      );
      if (acc.endedAt == null && endedAt != null) {
        acc.endedAt = endedAt;
      }
      if ((acc.notes == null || acc.notes!.isEmpty) && description.isNotEmpty) {
        acc.notes = description;
      }

      acc.sets.add(
        ParsedExternalSet(
          sourceExerciseName: exerciseName,
          setOrder: setIndexRaw + 1,
          rawRowIndex: rowCounter,
          setType: setType,
          rawWeight: weight,
          reps: reps > 0 ? reps : 1,
          rpe: rpe,
          supersetGroupId: supersetRaw.isEmpty ? null : supersetRaw,
          notes: exerciseNotes.isEmpty ? null : exerciseNotes,
        ),
      );
    }

    return _finalizeSessions(groups.values);
  }

  static List<ParsedExternalSession> _parseStrongRows(
    Iterable<List<String>> rows,
    Map<String, int> idx,
  ) {
    final weightCol =
        idx['weight'] ??
        idx['weight (kg)'] ??
        idx['weight (lbs)'] ??
        idx['weight (lb)'];
    final groups = <String, _SessionAccumulator>{};
    var rowCounter = 0;

    for (final row in rows) {
      rowCounter++;
      final exerciseName = _cell(row, idx['exercise name']);
      if (exerciseName.isEmpty) {
        continue;
      }
      final rawSetOrder = _cell(row, idx['set order']);
      final normSetOrder = rawSetOrder.toLowerCase();
      if (normSetOrder == 'rest timer' || normSetOrder == 'note') {
        continue;
      }

      final title = _cell(row, idx['workout name']);
      final workoutTitle = title.isEmpty ? 'Strong Workout' : title;
      final startedAt = _parseDateTime(_cell(row, idx['date']));
      if (startedAt == null) {
        continue;
      }

      final durationSeconds = _parseStrongDuration(_cell(row, idx['duration']));
      final workoutNotes = _cell(row, idx['workout notes']);
      final setNotes = _cell(row, idx['notes']);
      final explicitSetType = _cell(row, idx['set type']);
      final setType = explicitSetType.isNotEmpty
          ? _parseSetType(explicitSetType)
          : _parseSetType(rawSetOrder);
      final numericOrder =
          int.tryParse(rawSetOrder) ??
          (setType == WorkoutSetType.warmup ? 0 : rowCounter);
      final weight = _parseDouble(_cell(row, weightCol)) ?? 0.0;
      final reps = _parseInt(_cell(row, idx['reps'])) ?? 0;
      final rpe = _parseDouble(_cell(row, idx['rpe']));

      if (reps <= 0 && weight <= 0) {
        continue;
      }

      final key = _sessionDedupeKey(startedAt, workoutTitle);
      final acc = groups.putIfAbsent(
        key,
        () => _SessionAccumulator(
          workoutTitle: workoutTitle,
          startedAt: startedAt,
          endedAt: durationSeconds != null
              ? startedAt.add(Duration(seconds: durationSeconds))
              : null,
          durationOverrideSeconds: durationSeconds,
          notes: workoutNotes.isEmpty ? null : workoutNotes,
        ),
      );
      if (acc.durationOverrideSeconds == null && durationSeconds != null) {
        acc.durationOverrideSeconds = durationSeconds;
        acc.endedAt = startedAt.add(Duration(seconds: durationSeconds));
      }
      if ((acc.notes == null || acc.notes!.isEmpty) &&
          workoutNotes.isNotEmpty) {
        acc.notes = workoutNotes;
      }

      acc.sets.add(
        ParsedExternalSet(
          sourceExerciseName: exerciseName,
          setOrder: numericOrder,
          rawRowIndex: rowCounter,
          setType: setType,
          rawWeight: weight,
          reps: reps > 0 ? reps : 1,
          rpe: rpe,
          notes: setNotes.isEmpty ? null : setNotes,
        ),
      );
    }

    return _finalizeSessions(groups.values);
  }

  static List<ParsedExternalSession> _finalizeSessions(
    Iterable<_SessionAccumulator> accumulators,
  ) {
    final sessions = <ParsedExternalSession>[];
    for (final acc in accumulators) {
      if (acc.sets.isEmpty) {
        continue;
      }
      // Preserva el orden de aparición de ejercicios y ordena las series de cada
      // ejercicio por su índice (`setOrder`) usando `rawRowIndex` como desempate.
      final exerciseFirstIndex = <String, int>{};
      for (final s in acc.sets) {
        exerciseFirstIndex.putIfAbsent(
          s.sourceExerciseName,
          () => s.rawRowIndex,
        );
      }
      final sortedSets = List<ParsedExternalSet>.from(acc.sets)
        ..sort((a, b) {
          final exDiff = exerciseFirstIndex[a.sourceExerciseName]!.compareTo(
            exerciseFirstIndex[b.sourceExerciseName]!,
          );
          if (exDiff != 0) {
            return exDiff;
          }
          final orderDiff = a.setOrder.compareTo(b.setOrder);
          if (orderDiff != 0) {
            return orderDiff;
          }
          return a.rawRowIndex.compareTo(b.rawRowIndex);
        });

      final durationSeconds =
          acc.durationOverrideSeconds ??
          (acc.endedAt != null && acc.endedAt!.isAfter(acc.startedAt)
              ? acc.endedAt!.difference(acc.startedAt).inSeconds
              : 2700);
      final clampedDuration = durationSeconds.clamp(60, 21600);
      final endedAt = acc.endedAt != null && acc.endedAt!.isAfter(acc.startedAt)
          ? acc.endedAt!
          : acc.startedAt.add(Duration(seconds: clampedDuration));

      sessions.add(
        ParsedExternalSession(
          workoutTitle: acc.workoutTitle,
          startedAt: acc.startedAt,
          endedAt: endedAt,
          durationSeconds: clampedDuration,
          notes: acc.notes,
          sets: List<ParsedExternalSet>.unmodifiable(sortedSets),
        ),
      );
    }

    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  }

  static WorkoutSetType _parseSetType(String raw) {
    final norm = raw.trim().toLowerCase();
    if (norm == 'warmup' ||
        norm == 'warm up' ||
        norm == 'warm_up' ||
        norm == 'w') {
      return WorkoutSetType.warmup;
    }
    if (norm == 'dropset' ||
        norm == 'drop set' ||
        norm == 'drop_set' ||
        norm == 'drop' ||
        norm == 'd') {
      return WorkoutSetType.dropset;
    }
    if (norm == 'failure' || norm == 'fail' || norm == 'f') {
      return WorkoutSetType.failure;
    }
    if (norm == 'myorep' || norm == 'myo-rep' || norm == 'myo_rep') {
      return WorkoutSetType.myorep;
    }
    return WorkoutSetType.normal;
  }

  static String _sessionDedupeKey(DateTime startedAt, String title) {
    final utc = startedAt.toUtc();
    // Precisión a minuto para evitar duplicados por ligeras diferencias de segundos.
    final normalizedStamp = DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
    ).toIso8601String();
    return '$normalizedStamp|${title.trim().toLowerCase()}';
  }

  static String _cell(List<String> row, int? index) {
    if (index == null || index < 0 || index >= row.length) {
      return '';
    }
    return row[index].trim();
  }

  static double? _parseDouble(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  static int? _parseInt(String raw) {
    final asDouble = _parseDouble(raw);
    if (asDouble == null) {
      return null;
    }
    return asDouble.round();
  }

  static DateTime? _parseDateTime(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    // 1. ISO 8601 o formato `YYYY-MM-DD HH:MM:SS` (Strong / Hevy ISO).
    final isoAttempt = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
    if (isoAttempt != null) {
      return isoAttempt;
    }

    // 2. Formato estándar de Hevy: `10 Dec 2026, 10:30` o `10 Dec 2026 10:30`.
    final dmyMatch = RegExp(
      r'^(\d{1,2})\s+([A-Za-z]{3,9})\s+(\d{4})[,\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?$',
    ).firstMatch(trimmed);
    if (dmyMatch != null) {
      final day = int.tryParse(dmyMatch.group(1)!);
      final month = _monthNumber(dmyMatch.group(2)!);
      final year = int.tryParse(dmyMatch.group(3)!);
      final hour = int.tryParse(dmyMatch.group(4)!);
      final minute = int.tryParse(dmyMatch.group(5)!);
      final second = int.tryParse(dmyMatch.group(6) ?? '0') ?? 0;
      if (day != null &&
          month != null &&
          year != null &&
          hour != null &&
          minute != null) {
        return DateTime(year, month, day, hour, minute, second);
      }
    }

    // 3. Variante `Dec 10, 2026, 10:30`.
    final mdyMatch = RegExp(
      r'^([A-Za-z]{3,9})\s+(\d{1,2}),?\s+(\d{4})[,\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?$',
    ).firstMatch(trimmed);
    if (mdyMatch != null) {
      final month = _monthNumber(mdyMatch.group(1)!);
      final day = int.tryParse(mdyMatch.group(2)!);
      final year = int.tryParse(mdyMatch.group(3)!);
      final hour = int.tryParse(mdyMatch.group(4)!);
      final minute = int.tryParse(mdyMatch.group(5)!);
      final second = int.tryParse(mdyMatch.group(6) ?? '0') ?? 0;
      if (day != null &&
          month != null &&
          year != null &&
          hour != null &&
          minute != null) {
        return DateTime(year, month, day, hour, minute, second);
      }
    }

    return null;
  }

  static int? _monthNumber(String rawMonth) {
    final key = rawMonth.trim().toLowerCase().substring(
      0,
      math.min(3, rawMonth.trim().length),
    );
    return switch (key) {
      'jan' || 'ene' => 1,
      'feb' => 2,
      'mar' => 3,
      'apr' || 'abr' => 4,
      'may' => 5,
      'jun' => 6,
      'jul' => 7,
      'aug' || 'ago' => 8,
      'sep' => 9,
      'oct' => 10,
      'nov' => 11,
      'dec' || 'dic' => 12,
      _ => null,
    };
  }

  static int? _parseStrongDuration(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return null;
    }

    // `1h 15m`, `45m`, `1h 5m 30s`, `3600s`
    final unitMatches = RegExp(r'(\d+)\s*([hms])').allMatches(trimmed).toList();
    if (unitMatches.isNotEmpty) {
      var total = 0;
      for (final match in unitMatches) {
        final value = int.tryParse(match.group(1)!) ?? 0;
        switch (match.group(2)) {
          case 'h':
            total += value * 3600;
          case 'm':
            total += value * 60;
          case 's':
            total += value;
        }
      }
      if (total > 0) {
        return total;
      }
    }

    // `HH:MM:SS` o `MM:SS`
    final colonParts = trimmed.split(':').map(int.tryParse).toList();
    if (colonParts.length == 3 && !colonParts.contains(null)) {
      return colonParts[0]! * 3600 + colonParts[1]! * 60 + colonParts[2]!;
    }
    if (colonParts.length == 2 && !colonParts.contains(null)) {
      return colonParts[0]! * 60 + colonParts[1]!;
    }

    final plain = int.tryParse(trimmed);
    if (plain != null && plain > 0) {
      return plain < 240 ? plain * 60 : plain;
    }
    return null;
  }

  static String _detectDelimiter(String csv) {
    final firstLineEnd = csv.indexOf('\n');
    final headerLine = firstLineEnd == -1
        ? csv
        : csv.substring(0, firstLineEnd);
    final commas = ','.allMatches(headerLine).length;
    final semicolons = ';'.allMatches(headerLine).length;
    return semicolons > commas ? ';' : ',';
  }

  /// Parser RFC-4180 que respeta comillas dobles, comillas escapadas `""` y
  /// saltos de línea dentro de notas.
  static List<List<String>> _parseCsvTable(
    String input, {
    required String delimiter,
  }) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final currentCell = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            currentCell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentCell.write(ch);
        }
        continue;
      }

      if (ch == '"') {
        inQuotes = true;
      } else if (ch == delimiter) {
        currentRow.add(currentCell.toString());
        currentCell.clear();
      } else if (ch == '\r') {
        if (i + 1 < input.length && input[i + 1] == '\n') {
          i++;
        }
        currentRow.add(currentCell.toString());
        currentCell.clear();
        if (currentRow.any((c) => c.trim().isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else if (ch == '\n') {
        currentRow.add(currentCell.toString());
        currentCell.clear();
        if (currentRow.any((c) => c.trim().isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else {
        currentCell.write(ch);
      }
    }

    currentRow.add(currentCell.toString());
    if (currentRow.any((c) => c.trim().isNotEmpty)) {
      rows.add(currentRow);
    }
    return rows;
  }

  static String _normalizeName(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9\s]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static EquipmentType? _detectExplicitEquipmentHint(String norm) {
    if (norm.contains('barbell') || norm.contains('barra')) {
      return EquipmentType.barbell;
    }
    if (norm.contains('dumbbell') || norm.contains('mancuerna')) {
      return EquipmentType.dumbbells;
    }
    if (norm.contains('kettlebell') || norm.contains('pesa rusa')) {
      return EquipmentType.kettlebell;
    }
    if (norm.contains('cable') || norm.contains('polea')) {
      return EquipmentType.cable;
    }
    if (norm.contains('machine') || norm.contains('maquina')) {
      return EquipmentType.machine;
    }
    if (norm.contains('band') || norm.contains('banda')) {
      return EquipmentType.band;
    }
    if (norm.contains('bodyweight') || norm.contains('peso corporal')) {
      return EquipmentType.bodyweight;
    }
    return null;
  }

  static String _stripEquipmentWords(String norm) {
    const stopWords = <String>{
      'barbell',
      'dumbbell',
      'dumbbells',
      'cable',
      'machine',
      'bodyweight',
      'band',
      'resistance',
      'kettlebell',
      'barra',
      'mancuerna',
      'mancuernas',
      'polea',
      'maquina',
      'banda',
      'elastica',
      'con',
      'en',
      'de',
      'la',
      'el',
      'del',
    };
    return norm
        .split(' ')
        .where((w) => w.isNotEmpty && !stopWords.contains(w))
        .join(' ');
  }

  static double _tokenSimilarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) {
      return 0.0;
    }
    if (a == b) {
      return 1.0;
    }
    final tokensA = a.split(' ').where((t) => t.length >= 2).toSet();
    final tokensB = b.split(' ').where((t) => t.length >= 2).toSet();
    if (tokensA.isEmpty || tokensB.isEmpty) {
      return 0.0;
    }
    final intersection = tokensA.intersection(tokensB).length;
    final union = tokensA.union(tokensB).length;
    return intersection / union;
  }

  static EquipmentType _inferEquipment(String norm) {
    return _detectExplicitEquipmentHint(norm) ?? EquipmentType.bodyweight;
  }

  static MuscleGroup _inferMuscleGroup(String norm) {
    if (norm.contains('bench') ||
        norm.contains('chest') ||
        norm.contains('pec') ||
        norm.contains('pecho') ||
        norm.contains('push up') ||
        norm.contains('pushup') ||
        norm.contains('flexion')) {
      return MuscleGroup.chest;
    }
    if (norm.contains('row') ||
        norm.contains('remo') ||
        norm.contains('pull up') ||
        norm.contains('pullup') ||
        norm.contains('chin up') ||
        norm.contains('pulldown') ||
        norm.contains('jalon') ||
        norm.contains('lat') ||
        norm.contains('espalda')) {
      return MuscleGroup.back;
    }
    if (norm.contains('shoulder') ||
        norm.contains('overhead') ||
        norm.contains('militar') ||
        norm.contains('lateral raise') ||
        norm.contains('delt') ||
        norm.contains('hombro') ||
        norm.contains('face pull')) {
      return MuscleGroup.shoulders;
    }
    if (norm.contains('squat') ||
        norm.contains('sentadilla') ||
        norm.contains('leg press') ||
        norm.contains('prensa') ||
        norm.contains('leg extension') ||
        norm.contains('lunge') ||
        norm.contains('zancada') ||
        norm.contains('quad')) {
      return MuscleGroup.quads;
    }
    if (norm.contains('deadlift') ||
        norm.contains('rdl') ||
        norm.contains('peso muerto') ||
        norm.contains('hip thrust') ||
        norm.contains('glute') ||
        norm.contains('gluteo') ||
        norm.contains('hamstring') ||
        norm.contains('leg curl') ||
        norm.contains('femoral')) {
      return MuscleGroup.hamstringsGlutes;
    }
    if (norm.contains('bicep') ||
        norm.contains('curl') ||
        norm.contains('hammer')) {
      return MuscleGroup.biceps;
    }
    if (norm.contains('tricep') ||
        norm.contains('pushdown') ||
        norm.contains('skull') ||
        norm.contains('dip') ||
        norm.contains('fondos')) {
      return MuscleGroup.triceps;
    }
    return MuscleGroup.core;
  }

  static MovementPattern _inferMovementPattern(
    String norm,
    MuscleGroup muscle,
  ) {
    return switch (muscle) {
      MuscleGroup.chest =>
        norm.contains('fly') || norm.contains('apertura')
            ? MovementPattern.isolation
            : MovementPattern.horizontalPush,
      MuscleGroup.back =>
        norm.contains('pull up') ||
                norm.contains('chin up') ||
                norm.contains('pulldown') ||
                norm.contains('jalon')
            ? MovementPattern.verticalPull
            : MovementPattern.horizontalPull,
      MuscleGroup.shoulders =>
        norm.contains('press')
            ? MovementPattern.verticalPush
            : MovementPattern.isolation,
      MuscleGroup.quads =>
        norm.contains('extension')
            ? MovementPattern.isolation
            : MovementPattern.kneeDominant,
      MuscleGroup.hamstringsGlutes =>
        norm.contains('curl') || norm.contains('kickback')
            ? MovementPattern.isolation
            : MovementPattern.hipHinge,
      MuscleGroup.biceps || MuscleGroup.triceps => MovementPattern.isolation,
      MuscleGroup.core => MovementPattern.core,
    };
  }

  static const Map<String, String> _externalAliasMap = <String, String>{
    'bench press barbell': 'barbell_bench_press',
    'barbell bench press': 'barbell_bench_press',
    'bench press dumbbell': 'dumbbell_flat_bench_press',
    'dumbbell bench press': 'dumbbell_flat_bench_press',
    'incline bench press dumbbell': 'incline_dumbbell_press',
    'incline dumbbell bench press': 'incline_dumbbell_press',
    'incline bench press barbell': 'incline_barbell_bench_press',
    'chest press machine': 'machine_chest_press',
    'cable fly': 'cable_chest_fly',
    'cable crossover': 'cable_chest_fly',
    'pec deck': 'pec_deck_machine_fly',
    'chest fly machine': 'pec_deck_machine_fly',
    'push up': 'bodyweight_push_up',
    'push ups': 'bodyweight_push_up',
    'pushup': 'bodyweight_push_up',
    'pull up': 'pull_up',
    'pull ups': 'pull_up',
    'chin up': 'park_chin_up',
    'lat pulldown cable': 'lat_pulldown',
    'lat pulldown': 'lat_pulldown',
    'bent over row barbell': 'barbell_bent_over_row',
    'barbell row': 'barbell_bent_over_row',
    'seated row cable': 'seated_cable_row',
    'seated cable row': 'seated_cable_row',
    'chest supported row': 'chest_supported_machine_row',
    'dumbbell row': 'single_arm_dumbbell_row',
    'bent over one arm row dumbbell': 'single_arm_dumbbell_row',
    'overhead press barbell': 'barbell_overhead_press',
    'military press barbell': 'barbell_overhead_press',
    'shoulder press dumbbell': 'seated_dumbbell_shoulder_press',
    'seated overhead press dumbbell': 'seated_dumbbell_shoulder_press',
    'shoulder press machine': 'machine_shoulder_press',
    'lateral raise dumbbell': 'dumbbell_lateral_raise',
    'lateral raise cable': 'cable_lateral_raise',
    'face pull cable': 'cable_face_pull',
    'face pull': 'cable_face_pull',
    'squat barbell': 'barbell_back_squat',
    'back squat barbell': 'barbell_back_squat',
    'front squat barbell': 'barbell_front_squat',
    'goblet squat dumbbell': 'goblet_squat',
    'goblet squat kettlebell': 'kettlebell_goblet_squat',
    'leg press': 'leg_press_45',
    'leg press machine': 'leg_press_45',
    'hack squat machine': 'hack_squat_machine',
    'leg extension machine': 'leg_extension',
    'leg extension': 'leg_extension',
    'bulgarian split squat': 'bulgarian_split_squat_dumbbell',
    'bulgarian split squat dumbbell': 'bulgarian_split_squat_dumbbell',
    'romanian deadlift barbell': 'barbell_romanian_deadlift',
    'romanian deadlift dumbbell': 'dumbbell_romanian_deadlift',
    'deadlift barbell': 'barbell_conventional_deadlift',
    'conventional deadlift': 'barbell_conventional_deadlift',
    'hip thrust barbell': 'barbell_hip_thrust',
    'lying leg curl machine': 'lying_leg_curl',
    'lying leg curl': 'lying_leg_curl',
    'seated leg curl machine': 'seated_leg_curl_machine',
    'seated leg curl': 'seated_leg_curl_machine',
    'kettlebell swing': 'kettlebell_swing',
    'bicep curl dumbbell': 'alternating_dumbbell_curl',
    'biceps curl dumbbell': 'alternating_dumbbell_curl',
    'hammer curl dumbbell': 'dumbbell_hammer_curl',
    'bicep curl cable': 'cable_biceps_curl',
    'ez bar biceps curl': 'ez_bar_biceps_curl',
    'triceps pushdown cable': 'cable_rope_triceps_pushdown',
    'triceps rope pushdown': 'cable_rope_triceps_pushdown',
    'skullcrusher dumbbell': 'dumbbell_skull_crusher',
    'plank': 'forearm_plank',
    'pallof press': 'cable_pallof_press',
    'dead bug': 'dead_bug',
    'side plank': 'side_plank',
    'hanging knee raise': 'hanging_knee_raise',
  };
}

class _SessionAccumulator {
  _SessionAccumulator({
    required this.workoutTitle,
    required this.startedAt,
    this.endedAt,
    this.durationOverrideSeconds,
    this.notes,
  });

  final String workoutTitle;
  final DateTime startedAt;
  DateTime? endedAt;
  int? durationOverrideSeconds;
  String? notes;
  final List<ParsedExternalSet> sets = <ParsedExternalSet>[];
}
