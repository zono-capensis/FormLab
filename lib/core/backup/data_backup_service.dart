import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/progress/domain/body_measurement.dart';
import '../../features/workout/domain/cardio_session.dart';
import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/mesocycle.dart';
import '../../features/workout/domain/routine.dart';
import '../../features/workout/domain/workout_session.dart';
import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../database/models/daily_checkin.dart';
import '../logging/app_logger.dart';
import '../units/weight_unit_formatter.dart';

/// Contenedor validado de un respaldo local completo de FormLab.
///
/// Por seguridad y privacidad, nunca incluye la API Key de Gemini ni las fotos
/// privadas de progreso (que permanecen localmente en el dispositivo).
class FormLabBackupBundle {
  const FormLabBackupBundle({
    this.backupVersion = currentBackupVersion,
    required this.schemaVersion,
    required this.exportedAt,
    required this.customExercises,
    required this.routines,
    required this.workoutSessions,
    required this.cardioSessions,
    required this.dailyCheckins,
    required this.mesocycles,
    this.bodyMeasurements = const <BodyMeasurement>[],
  });

  static const String backupSource = 'formlab_backup';
  static const int currentBackupVersion = 2;
  static const int minSupportedBackupVersion = 1;
  static const int maxSupportedBackupVersion = 2;
  static const int currentSchemaVersion = 1;

  /// Versión del formato de respaldo JSON, independiente de la versión SQLite.
  final int backupVersion;
  final int schemaVersion;
  final DateTime exportedAt;
  final List<Exercise> customExercises;
  final List<Routine> routines;
  final List<WorkoutSession> workoutSessions;
  final List<CardioSession> cardioSessions;
  final List<DailyCheckin> dailyCheckins;
  final List<Mesocycle> mesocycles;
  final List<BodyMeasurement> bodyMeasurements;

  int get totalSetsCount =>
      workoutSessions.fold<int>(0, (sum, s) => sum + s.sets.length);

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'source': backupSource,
      'backupVersion': backupVersion,
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'customExercises': customExercises
          .map(_exerciseToBackupJson)
          .toList(growable: false),
      'routines': routines.map(_routineToBackupJson).toList(growable: false),
      'workoutSessions': workoutSessions
          .map(_sessionToBackupJson)
          .toList(growable: false),
      'cardioSessions': cardioSessions
          .map(_cardioToBackupJson)
          .toList(growable: false),
      'dailyCheckins': dailyCheckins
          .map(_checkinToBackupJson)
          .toList(growable: false),
      'mesocycles': mesocycles
          .map(_mesocycleToBackupJson)
          .toList(growable: false),
      'bodyMeasurements': bodyMeasurements
          .map(_bodyMeasurementToBackupJson)
          .toList(growable: false),
    };
  }

  String toPrettyJson() =>
      const JsonEncoder.withIndent('  ').convert(toJsonMap());

  static Map<String, Object?> _exerciseToBackupJson(Exercise e) {
    return <String, Object?>{
      'id': e.id,
      'name': e.name,
      'description': e.description,
      'primaryMuscle': e.primaryMuscle.dbValue,
      'secondaryMuscles': e.secondaryMuscles,
      'movementPattern': e.movementPattern.dbValue,
      'equipment': e.equipment.dbValue,
      'fatigueLevel': e.fatigueLevel.dbValue,
      'jointFriendlyTags': e.jointFriendlyTags,
      'postureCues': e.postureCues,
      'commonMistake': e.commonMistake,
      'impactLevel': e.impactLevel.dbValue,
      'difficulty': e.difficulty.dbValue,
      'jointLoadTags': e.jointLoadTags,
      'environment': e.environment.dbValue,
      if (e.nameEn != null) 'nameEn': e.nameEn,
      if (e.descriptionEn != null) 'descriptionEn': e.descriptionEn,
      if (e.postureCuesEn.isNotEmpty) 'postureCuesEn': e.postureCuesEn,
      if (e.effectiveCommonMistakes.isNotEmpty)
        'commonMistakes': e.effectiveCommonMistakes,
      if (e.commonMistakesEn.isNotEmpty) 'commonMistakesEn': e.commonMistakesEn,
      'isCustom': true,
    };
  }

  static Map<String, Object?> _routineToBackupJson(Routine r) {
    return <String, Object?>{
      'name': r.name,
      'description': r.description,
      'goal': r.goal.dbValue,
      'daysPerWeek': r.daysPerWeek,
      'estimatedMinutes': r.estimatedMinutes,
      'isGenerated': r.isGenerated,
      'createdAt': r.createdAt.toIso8601String(),
      'days': r.days
          .map(
            (d) => <String, Object?>{
              'dayIndex': d.dayIndex,
              'dayName': d.dayName,
              'exercises': d.exercises
                  .map(
                    (ex) => <String, Object?>{
                      'exerciseId': ex.exerciseId,
                      'orderIndex': ex.orderIndex,
                      'targetSets': ex.targetSets,
                      'targetReps': ex.targetReps,
                      if (ex.targetRepMin != null)
                        'targetRepMin': ex.targetRepMin,
                      if (ex.targetRepMax != null)
                        'targetRepMax': ex.targetRepMax,
                      if (ex.weightIncrementKg != null)
                        'weightIncrementKg': ex.weightIncrementKg,
                      'restSeconds': ex.restSeconds,
                    },
                  )
                  .toList(growable: false),
            },
          )
          .toList(growable: false),
    };
  }

  static Map<String, Object?> _sessionToBackupJson(WorkoutSession s) {
    return <String, Object?>{
      'routineDayName': s.routineDayName,
      'startedAt': s.startedAt.toIso8601String(),
      'endedAt': s.endedAt.toIso8601String(),
      'durationSeconds': s.durationSeconds,
      'totalVolume': s.totalVolume,
      'estimatedCalories': s.estimatedCalories,
      if (s.notes != null) 'notes': s.notes,
      'sets': s.sets
          .map(
            (set) => <String, Object?>{
              'exerciseId': set.exerciseId,
              'setNumber': set.setNumber,
              'weightKg': set.weightKg,
              'reps': set.reps,
              'isCompleted': set.isCompleted,
              if (set.completedAt != null)
                'completedAt': set.completedAt!.toIso8601String(),
              'setType': set.setType.dbValue,
              if (set.supersetGroupId != null)
                'supersetGroupId': set.supersetGroupId,
              if (set.rir != null) 'rir': set.rir,
              if (set.rpe != null) 'rpe': set.rpe,
            },
          )
          .toList(growable: false),
    };
  }

  static Map<String, Object?> _cardioToBackupJson(CardioSession c) {
    return <String, Object?>{
      'type': c.type.dbValue,
      'durationMinutes': c.durationMinutes,
      if (c.inclinePercent != null) 'inclinePercent': c.inclinePercent,
      if (c.speedKmh != null) 'speedKmh': c.speedKmh,
      if (c.distanceKm != null) 'distanceKm': c.distanceKm,
      if (c.steps != null) 'steps': c.steps,
      'estimatedCalories': c.estimatedCalories,
      if (c.notes != null) 'notes': c.notes,
      'createdAt': c.createdAt.toIso8601String(),
    };
  }

  static Map<String, Object?> _checkinToBackupJson(DailyCheckin c) {
    return <String, Object?>{
      'checkinDate': c.checkinDate,
      if (c.sleepHours != null) 'sleepHours': c.sleepHours,
      if (c.sleepQuality != null) 'sleepQuality': c.sleepQuality,
      if (c.energyLevel != null) 'energyLevel': c.energyLevel,
      if (c.stressLevel != null) 'stressLevel': c.stressLevel,
      if (c.sorenessLevel != null) 'sorenessLevel': c.sorenessLevel,
      'soreMuscles': c.soreMuscles,
      if (c.readinessScore != null) 'readinessScore': c.readinessScore,
      'readinessStatus': c.readinessStatus.dbValue,
      if (c.notes != null) 'notes': c.notes,
      'createdAt': c.createdAt.toIso8601String(),
      'updatedAt': c.updatedAt.toIso8601String(),
    };
  }

  static Map<String, Object?> _mesocycleToBackupJson(Mesocycle m) {
    return <String, Object?>{
      'name': m.name,
      'totalWeeks': m.totalWeeks,
      'currentWeek': m.currentWeek,
      'includeDeloadWeek': m.includeDeloadWeek,
      'startDate': m.startDate.toIso8601String(),
      'isActive': m.isActive,
      if (m.notes != null) 'notes': m.notes,
    };
  }

  static Map<String, Object?> _bodyMeasurementToBackupJson(BodyMeasurement m) {
    return <String, Object?>{
      'recordedAt': m.recordedAt.toIso8601String(),
      if (m.weightKg != null) 'weightKg': m.weightKg,
      if (m.bodyFatPercent != null) 'bodyFatPercent': m.bodyFatPercent,
      if (m.waistCm != null) 'waistCm': m.waistCm,
      if (m.chestCm != null) 'chestCm': m.chestCm,
      if (m.armLeftCm != null) 'armLeftCm': m.armLeftCm,
      if (m.armRightCm != null) 'armRightCm': m.armRightCm,
      if (m.thighLeftCm != null) 'thighLeftCm': m.thighLeftCm,
      if (m.thighRightCm != null) 'thighRightCm': m.thighRightCm,
      if (m.hipCm != null) 'hipCm': m.hipCm,
      if (m.neckCm != null) 'neckCm': m.neckCm,
      if (m.notes != null) 'notes': m.notes,
    };
  }
}

/// Resultado cuantitativo tras restaurar/fusionar un respaldo JSON en SQLite.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.customExercisesRestored,
    required this.routinesRestored,
    required this.sessionsRestored,
    required this.cardioRestored,
    required this.checkinsRestored,
    required this.mesocyclesRestored,
    this.bodyMeasurementsRestored = 0,
  });

  final int customExercisesRestored;
  final int routinesRestored;
  final int sessionsRestored;
  final int cardioRestored;
  final int checkinsRestored;
  final int mesocyclesRestored;
  final int bodyMeasurementsRestored;
}

/// Servicio local de exportación JSON/CSV y restauración validada para FormLab.
class DataBackupService {
  DataBackupService({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  /// Construye un respaldo completo desde SQLite (nunca incluye API Keys ni fotos privadas).
  Future<FormLabBackupBundle> buildFullBackup({DateTime? now}) async {
    final results = await Future.wait<Object>(<Future<Object>>[
      _database.getCustomExercises(),
      _database.getRoutines(),
      _database.getRecentWorkoutSessions(limit: 10000),
      _database.getRecentCardioSessions(limit: 10000),
      _database.getRecentCheckins(limit: 3650),
      _database.getMesocycles(),
      _database.getBodyMeasurements(limit: 5000),
    ]);

    return FormLabBackupBundle(
      backupVersion: FormLabBackupBundle.currentBackupVersion,
      schemaVersion: FormLabBackupBundle.currentSchemaVersion,
      exportedAt: now ?? DateTime.now(),
      customExercises: results[0] as List<Exercise>,
      routines: results[1] as List<Routine>,
      workoutSessions: results[2] as List<WorkoutSession>,
      cardioSessions: results[3] as List<CardioSession>,
      dailyCheckins: results[4] as List<DailyCheckin>,
      mesocycles: results[5] as List<Mesocycle>,
      bodyMeasurements: results[6] as List<BodyMeasurement>,
    );
  }

  /// Exporta el respaldo completo como JSON formateado (sin incluir la API Key de Gemini).
  Future<String> exportFullBackupJson({DateTime? now}) async {
    final bundle = await buildFullBackup(now: now);
    return bundle.toPrettyJson();
  }

  /// Valida y parsea un respaldo JSON exportado previamente.
  FormLabBackupBundle? parseBackupJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      if (decoded['source'] != FormLabBackupBundle.backupSource) {
        return null;
      }

      final int backupVersion;
      if (decoded.containsKey('backupVersion')) {
        final rawBackupVersion = decoded['backupVersion'];
        if (rawBackupVersion is! int) {
          return null;
        }
        if (rawBackupVersion < FormLabBackupBundle.minSupportedBackupVersion ||
            rawBackupVersion > FormLabBackupBundle.maxSupportedBackupVersion) {
          return null;
        }
        backupVersion = rawBackupVersion;
      } else {
        // Compatibilidad retroactiva con respaldos v1.6/v1.7.0 que solo
        // incluían `schemaVersion: 1` sin el campo `backupVersion`.
        final rawLegacySchema = decoded['schemaVersion'];
        if (rawLegacySchema is! int ||
            rawLegacySchema != FormLabBackupBundle.currentSchemaVersion) {
          return null;
        }
        backupVersion = FormLabBackupBundle.currentBackupVersion;
      }

      final rawSchemaVersion = decoded['schemaVersion'];
      final schemaVersion = rawSchemaVersion is int
          ? rawSchemaVersion
          : FormLabBackupBundle.currentSchemaVersion;
      if (schemaVersion < 1) {
        return null;
      }

      final exportedAt =
          DateTime.tryParse((decoded['exportedAt'] as String?) ?? '') ??
          DateTime.now();

      final customExercises =
          (decoded['customExercises'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseExercise)
              .whereType<Exercise>()
              .toList(growable: false);

      final routines =
          (decoded['routines'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseRoutine)
              .whereType<Routine>()
              .toList(growable: false);

      final sessions =
          (decoded['workoutSessions'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseSession)
              .whereType<WorkoutSession>()
              .toList(growable: false);

      final cardio =
          (decoded['cardioSessions'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseCardio)
              .whereType<CardioSession>()
              .toList(growable: false);

      final checkins =
          (decoded['dailyCheckins'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseCheckin)
              .whereType<DailyCheckin>()
              .toList(growable: false);

      final mesocycles =
          (decoded['mesocycles'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseMesocycle)
              .whereType<Mesocycle>()
              .toList(growable: false);

      final bodyMeasurements =
          (decoded['bodyMeasurements'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_parseBodyMeasurement)
              .whereType<BodyMeasurement>()
              .toList(growable: false);

      return FormLabBackupBundle(
        backupVersion: backupVersion,
        schemaVersion: schemaVersion,
        exportedAt: exportedAt,
        customExercises: customExercises,
        routines: routines,
        workoutSessions: sessions,
        cardioSessions: cardio,
        dailyCheckins: checkins,
        mesocycles: mesocycles,
        bodyMeasurements: bodyMeasurements,
      );
    } catch (e, st) {
      logAppError('DataBackupService.parseBackupJson', e, st);
      return null;
    }
  }

  /// Restaura y fusiona de forma atómica el respaldo validado dentro de una
  /// única transacción SQLite para evitar importaciones parciales.
  Future<BackupRestoreResult> restoreBackup(FormLabBackupBundle bundle) async {
    return _database.runInTransaction((txn) async {
      var customCount = 0;
      for (final exercise in bundle.customExercises) {
        await _database.upsertExerciseOn(
          txn,
          exercise.copyWith(isCustom: true),
        );
        customCount++;
      }

      final exerciseRows = await txn.query(
        DatabaseTables.exercises,
        columns: const <String>[DatabaseTables.exerciseId],
      );
      final validExerciseIds = exerciseRows
          .map((row) => row[DatabaseTables.exerciseId] as String)
          .toSet();

      final routineRows = await txn.query(
        DatabaseTables.routines,
        columns: const <String>[
          DatabaseTables.routineName,
          DatabaseTables.routineCreatedAt,
        ],
      );
      final existingRoutineKeys = routineRows
          .map(
            (r) =>
                '${(r[DatabaseTables.routineName] as String).trim().toLowerCase()}|'
                '${DateTime.parse(r[DatabaseTables.routineCreatedAt] as String).toIso8601String()}',
          )
          .toSet();

      var routinesCount = 0;
      for (final routine in bundle.routines) {
        final key =
            '${routine.name.trim().toLowerCase()}|${routine.createdAt.toIso8601String()}';
        if (existingRoutineKeys.contains(key)) {
          continue;
        }
        final validDays = routine.days
            .map(
              (day) => day.copyWith(
                exercises: day.exercises
                    .where((ex) => validExerciseIds.contains(ex.exerciseId))
                    .toList(growable: false),
              ),
            )
            .where((day) => day.exercises.isNotEmpty)
            .toList(growable: false);
        if (validDays.isEmpty) {
          continue;
        }
        await _database.saveRoutineOn(txn, routine.copyWith(days: validDays));
        existingRoutineKeys.add(key);
        routinesCount++;
      }

      final sessionRows = await txn.query(
        DatabaseTables.workoutSessions,
        columns: const <String>[
          DatabaseTables.workoutSessionStartedAt,
          DatabaseTables.workoutSessionRoutineDayName,
        ],
      );
      final existingSessionKeys = sessionRows
          .map(
            (s) =>
                '${DateTime.parse(s[DatabaseTables.workoutSessionStartedAt] as String).toIso8601String()}|'
                '${s[DatabaseTables.workoutSessionRoutineDayName] as String}',
          )
          .toSet();

      var sessionsCount = 0;
      for (final session in bundle.workoutSessions) {
        final key =
            '${session.startedAt.toIso8601String()}|${session.routineDayName}';
        if (existingSessionKeys.contains(key)) {
          continue;
        }
        final validSets = session.sets
            .where((s) => validExerciseIds.contains(s.exerciseId))
            .toList(growable: false);
        await _database.saveWorkoutSessionOn(txn, session, validSets);
        existingSessionKeys.add(key);
        sessionsCount++;
      }

      final cardioRows = await txn.query(
        DatabaseTables.cardioSessions,
        columns: const <String>[
          DatabaseTables.cardioCreatedAt,
          DatabaseTables.cardioType,
        ],
      );
      final existingCardioKeys = cardioRows
          .map(
            (c) =>
                '${DateTime.parse(c[DatabaseTables.cardioCreatedAt] as String).toIso8601String()}|'
                '${c[DatabaseTables.cardioType] as String}',
          )
          .toSet();

      var cardioCount = 0;
      for (final cardio in bundle.cardioSessions) {
        final key =
            '${cardio.createdAt.toIso8601String()}|${cardio.type.dbValue}';
        if (existingCardioKeys.contains(key)) {
          continue;
        }
        await _database.saveCardioSessionOn(txn, cardio);
        existingCardioKeys.add(key);
        cardioCount++;
      }

      var checkinsCount = 0;
      for (final checkin in bundle.dailyCheckins) {
        final existing = await _database.getCheckinByDateOn(
          txn,
          checkin.checkinDate,
        );
        if (existing != null &&
            !checkin.updatedAt.toUtc().isAfter(existing.updatedAt.toUtc())) {
          continue;
        }
        await _database.upsertDailyCheckinOn(txn, checkin);
        checkinsCount++;
      }

      final mesoRows = await txn.query(
        DatabaseTables.mesocycles,
        columns: const <String>[
          DatabaseTables.mesocycleName,
          DatabaseTables.mesocycleStartDate,
        ],
      );
      final existingMesoKeys = mesoRows
          .map(
            (m) =>
                '${(m[DatabaseTables.mesocycleName] as String).trim().toLowerCase()}|'
                '${DateTime.parse(m[DatabaseTables.mesocycleStartDate] as String).toIso8601String()}',
          )
          .toSet();

      var mesoCount = 0;
      for (final meso in bundle.mesocycles) {
        final key =
            '${meso.name.trim().toLowerCase()}|${meso.startDate.toIso8601String()}';
        if (existingMesoKeys.contains(key)) {
          continue;
        }
        await _database.saveMesocycleOn(txn, meso);
        existingMesoKeys.add(key);
        mesoCount++;
      }

      final measurementRows = await txn.query(
        DatabaseTables.bodyMeasurements,
        columns: const <String>[DatabaseTables.bodyMeasurementRecordedAt],
      );
      final existingMeasurementKeys = measurementRows
          .map(
            (m) => DateTime.parse(
              m[DatabaseTables.bodyMeasurementRecordedAt] as String,
            ).toIso8601String(),
          )
          .toSet();

      var measurementsCount = 0;
      for (final measurement in bundle.bodyMeasurements) {
        final key = measurement.recordedAt.toIso8601String();
        if (existingMeasurementKeys.contains(key)) {
          continue;
        }
        await _database.saveBodyMeasurementOn(txn, measurement);
        existingMeasurementKeys.add(key);
        measurementsCount++;
      }

      return BackupRestoreResult(
        customExercisesRestored: customCount,
        routinesRestored: routinesCount,
        sessionsRestored: sessionsCount,
        cardioRestored: cardioCount,
        checkinsRestored: checkinsCount,
        mesocyclesRestored: mesoCount,
        bodyMeasurementsRestored: measurementsCount,
      );
    });
  }

  /// Genera un CSV limpio listo para Excel / Google Sheets con las series registradas.
  Future<String> exportWorkoutsCsv({
    WeightUnit unit = WeightUnit.kg,
    String languageCode = 'es',
    List<WorkoutSession>? overrideSessions,
    List<Exercise>? overrideCatalog,
  }) async {
    final sessions =
        overrideSessions ??
        await _database.getRecentWorkoutSessions(limit: 10000);
    final catalog = overrideCatalog ?? await _database.getExercises();
    final exerciseNames = <String, String>{
      for (final e in catalog) e.id: e.localizedName(languageCode),
    };

    final buffer = StringBuffer()
      ..writeln('date,routine,exercise,set_type,weight,unit,reps,rir,rpe');

    for (final session in sessions) {
      final date = DailyCheckin.formatIsoDate(session.endedAt);
      for (final set in session.sets) {
        if (!set.isCompleted) {
          continue;
        }
        final exerciseName = exerciseNames[set.exerciseId] ?? set.exerciseId;
        final weightDisplay = WeightUnitFormatter.formatNumber(
          set.weightKg,
          unit,
        );
        final rirText = set.rir != null ? '${set.rir}' : '';
        final rpeText = set.rpe != null
            ? (set.rpe == set.rpe!.roundToDouble()
                  ? '${set.rpe!.toInt()}'
                  : set.rpe!.toStringAsFixed(1))
            : '';

        buffer.writeln(
          <String>[
            _csvCell(date),
            _csvCell(session.routineDayName),
            _csvCell(exerciseName),
            _csvCell(set.setType.dbValue),
            _csvCell(weightDisplay),
            _csvCell(unit.label),
            _csvCell('${set.reps}'),
            _csvCell(rirText),
            _csvCell(rpeText),
          ].join(','),
        );
      }
    }

    return buffer.toString();
  }

  /// Escribe el archivo JSON en almacenamiento temporal y abre la hoja de compartir.
  Future<String> shareBackupJsonFile({DateTime? now}) async {
    final timestamp = DailyCheckin.formatIsoDate(now ?? DateTime.now());
    final jsonContent = await exportFullBackupJson(now: now);
    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, 'formlab_backup_$timestamp.json');
    await File(filePath).writeAsString(jsonContent);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(filePath, mimeType: 'application/json')],
        subject: 'FormLab Backup ($timestamp)',
      ),
    );
    return filePath;
  }

  /// Escribe el archivo CSV en almacenamiento temporal y abre la hoja de compartir.
  Future<String> shareWorkoutsCsvFile({
    WeightUnit unit = WeightUnit.kg,
    String languageCode = 'es',
    DateTime? now,
  }) async {
    final timestamp = DailyCheckin.formatIsoDate(now ?? DateTime.now());
    final csvContent = await exportWorkoutsCsv(
      unit: unit,
      languageCode: languageCode,
    );
    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, 'formlab_workouts_$timestamp.csv');
    await File(filePath).writeAsString(csvContent);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(filePath, mimeType: 'text/csv')],
        subject: 'FormLab Workouts CSV ($timestamp)',
      ),
    );
    return filePath;
  }

  /// Abre el selector nativo de archivos para elegir un `.json` de respaldo.
  Future<String?> pickBackupJsonFileContent() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['json'],
      );
      if (file == null) {
        return null;
      }
      return await file.xFile.readAsString();
    } catch (e, st) {
      logAppError('DataBackupService.pickBackupJsonFileContent', e, st);
      return null;
    }
  }

  static String _csvCell(String raw) {
    final needsQuotes =
        raw.contains(',') || raw.contains('"') || raw.contains('\n');
    if (!needsQuotes) {
      return raw;
    }
    return '"${raw.replaceAll('"', '""')}"';
  }

  static Exercise? _parseExercise(Map<String, dynamic> map) {
    final id = (map['id'] as String?)?.trim();
    final name = (map['name'] as String?)?.trim();
    if (id == null || id.isEmpty || name == null || name.isEmpty) {
      return null;
    }
    return Exercise(
      id: id,
      name: name,
      description: (map['description'] as String?) ?? '',
      primaryMuscle: MuscleGroup.fromDbValue(
        (map['primaryMuscle'] as String?) ?? 'core',
      ),
      secondaryMuscles:
          (map['secondaryMuscles'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      movementPattern: MovementPattern.fromDbValue(
        (map['movementPattern'] as String?) ?? 'isolation',
      ),
      equipment: EquipmentType.fromDbValue(
        (map['equipment'] as String?) ?? 'bodyweight',
      ),
      fatigueLevel: FatigueLevel.fromDbValue(
        (map['fatigueLevel'] as String?) ?? 'medium',
      ),
      jointFriendlyTags:
          (map['jointFriendlyTags'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      postureCues: (map['postureCues'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false),
      commonMistake: (map['commonMistake'] as String?) ?? '',
      impactLevel: ImpactLevel.fromDbValue(map['impactLevel'] as String?),
      difficulty: ExerciseDifficulty.fromDbValue(map['difficulty'] as String?),
      jointLoadTags:
          (map['jointLoadTags'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      environment: ExerciseEnvironment.fromDbValue(
        map['environment'] as String?,
      ),
      nameEn: map['nameEn'] as String?,
      descriptionEn: map['descriptionEn'] as String?,
      postureCuesEn:
          (map['postureCuesEn'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      commonMistakes:
          (map['commonMistakes'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      commonMistakesEn:
          (map['commonMistakesEn'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(growable: false),
      isCustom: true,
    );
  }

  static Routine? _parseRoutine(Map<String, dynamic> map) {
    final name = (map['name'] as String?)?.trim();
    if (name == null || name.isEmpty) {
      return null;
    }
    final rawDays = (map['days'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
    final days = <RoutineDay>[];
    for (final dayMap in rawDays) {
      final dayIndex = (dayMap['dayIndex'] as num?)?.toInt() ?? days.length + 1;
      final dayName = (dayMap['dayName'] as String?) ?? 'Día $dayIndex';
      final rawEx = (dayMap['exercises'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList();
      final exercises = <RoutineExercise>[];
      for (var i = 0; i < rawEx.length; i++) {
        final exMap = rawEx[i];
        final exId = (exMap['exerciseId'] as String?)?.trim();
        if (exId == null || exId.isEmpty) {
          continue;
        }
        exercises.add(
          RoutineExercise(
            dayIndex: dayIndex,
            dayName: dayName,
            exerciseId: exId,
            orderIndex: (exMap['orderIndex'] as num?)?.toInt() ?? i,
            targetSets: (exMap['targetSets'] as num?)?.toInt() ?? 3,
            targetReps: (exMap['targetReps'] as String?) ?? '8-12',
            targetRepMin: (exMap['targetRepMin'] as num?)?.toInt(),
            targetRepMax: (exMap['targetRepMax'] as num?)?.toInt(),
            weightIncrementKg: (exMap['weightIncrementKg'] as num?)?.toDouble(),
            restSeconds: (exMap['restSeconds'] as num?)?.toInt() ?? 90,
          ),
        );
      }
      days.add(
        RoutineDay(dayIndex: dayIndex, dayName: dayName, exercises: exercises),
      );
    }

    return Routine(
      name: name,
      description: (map['description'] as String?) ?? '',
      goal: RoutineGoal.fromDbValue(
        (map['goal'] as String?) ?? 'recomposition',
      ),
      daysPerWeek:
          (map['daysPerWeek'] as num?)?.toInt() ?? days.length.clamp(1, 7),
      estimatedMinutes: (map['estimatedMinutes'] as num?)?.toInt() ?? 45,
      isGenerated: (map['isGenerated'] as bool?) ?? false,
      createdAt:
          DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      days: days,
    );
  }

  static WorkoutSession? _parseSession(Map<String, dynamic> map) {
    final dayName = (map['routineDayName'] as String?)?.trim();
    if (dayName == null || dayName.isEmpty) {
      return null;
    }
    final startedAt =
        DateTime.tryParse((map['startedAt'] as String?) ?? '') ??
        DateTime.now();
    final endedAt =
        DateTime.tryParse((map['endedAt'] as String?) ?? '') ?? startedAt;
    final rawSets = (map['sets'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
    final sets = <WorkoutSet>[];
    for (final setMap in rawSets) {
      final exId = (setMap['exerciseId'] as String?)?.trim();
      if (exId == null || exId.isEmpty) {
        continue;
      }
      sets.add(
        WorkoutSet(
          exerciseId: exId,
          setNumber: (setMap['setNumber'] as num?)?.toInt() ?? sets.length + 1,
          weightKg: (setMap['weightKg'] as num?)?.toDouble() ?? 0,
          reps: (setMap['reps'] as num?)?.toInt() ?? 0,
          isCompleted: (setMap['isCompleted'] as bool?) ?? true,
          completedAt: setMap['completedAt'] is String
              ? DateTime.tryParse(setMap['completedAt'] as String)
              : null,
          setType: WorkoutSetType.fromDbValue(setMap['setType'] as String?),
          supersetGroupId: setMap['supersetGroupId'] as String?,
          rir: (setMap['rir'] as num?)?.toInt(),
          rpe: (setMap['rpe'] as num?)?.toDouble(),
        ),
      );
    }

    return WorkoutSession(
      routineDayName: dayName,
      startedAt: startedAt,
      endedAt: endedAt,
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 60,
      totalVolume: (map['totalVolume'] as num?)?.toDouble() ?? 0,
      estimatedCalories: (map['estimatedCalories'] as num?)?.toInt() ?? 0,
      notes: map['notes'] as String?,
      sets: sets,
    );
  }

  static CardioSession? _parseCardio(Map<String, dynamic> map) {
    final duration = (map['durationMinutes'] as num?)?.toInt();
    if (duration == null || duration <= 0) {
      return null;
    }
    return CardioSession(
      type: CardioType.fromDbValue((map['type'] as String?) ?? 'walk'),
      durationMinutes: duration,
      inclinePercent: (map['inclinePercent'] as num?)?.toDouble(),
      speedKmh: (map['speedKmh'] as num?)?.toDouble(),
      distanceKm: (map['distanceKm'] as num?)?.toDouble(),
      steps: (map['steps'] as num?)?.toInt(),
      estimatedCalories: (map['estimatedCalories'] as num?)?.toInt() ?? 0,
      notes: map['notes'] as String?,
      createdAt:
          DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  static DailyCheckin? _parseCheckin(Map<String, dynamic> map) {
    final date = (map['checkinDate'] as String?)?.trim();
    if (date == null || date.isEmpty) {
      return null;
    }
    final createdAt =
        DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
        DateTime.now();
    final updatedAt =
        DateTime.tryParse((map['updatedAt'] as String?) ?? '') ?? createdAt;
    return DailyCheckin(
      checkinDate: date,
      sleepHours: (map['sleepHours'] as num?)?.toDouble(),
      sleepQuality: (map['sleepQuality'] as num?)?.toInt(),
      energyLevel: (map['energyLevel'] as num?)?.toInt(),
      stressLevel: (map['stressLevel'] as num?)?.toInt(),
      sorenessLevel: (map['sorenessLevel'] as num?)?.toInt(),
      soreMuscles: (map['soreMuscles'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false),
      readinessScore: (map['readinessScore'] as num?)?.toInt(),
      readinessStatus: ReadinessLevel.fromDbValue(
        (map['readinessStatus'] as String?) ?? 'pending',
      ),
      notes: map['notes'] as String?,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static Mesocycle? _parseMesocycle(Map<String, dynamic> map) {
    final name = (map['name'] as String?)?.trim();
    if (name == null || name.isEmpty) {
      return null;
    }
    return Mesocycle(
      name: name,
      totalWeeks: (map['totalWeeks'] as num?)?.toInt() ?? 5,
      currentWeek: (map['currentWeek'] as num?)?.toInt() ?? 1,
      includeDeloadWeek: (map['includeDeloadWeek'] as bool?) ?? true,
      startDate:
          DateTime.tryParse((map['startDate'] as String?) ?? '') ??
          DateTime.now(),
      isActive: (map['isActive'] as bool?) ?? false,
      notes: map['notes'] as String?,
    );
  }

  static BodyMeasurement? _parseBodyMeasurement(Map<String, dynamic> map) {
    final recordedAt = DateTime.tryParse((map['recordedAt'] as String?) ?? '');
    if (recordedAt == null) {
      return null;
    }
    final measurement = BodyMeasurement(
      recordedAt: recordedAt,
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      bodyFatPercent: (map['bodyFatPercent'] as num?)?.toDouble(),
      waistCm: (map['waistCm'] as num?)?.toDouble(),
      chestCm: (map['chestCm'] as num?)?.toDouble(),
      armLeftCm: (map['armLeftCm'] as num?)?.toDouble(),
      armRightCm: (map['armRightCm'] as num?)?.toDouble(),
      thighLeftCm: (map['thighLeftCm'] as num?)?.toDouble(),
      thighRightCm: (map['thighRightCm'] as num?)?.toDouble(),
      hipCm: (map['hipCm'] as num?)?.toDouble(),
      neckCm: (map['neckCm'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
    );
    if (!measurement.hasAnyMetric &&
        (measurement.notes == null || measurement.notes!.trim().isEmpty)) {
      return null;
    }
    return measurement;
  }
}
