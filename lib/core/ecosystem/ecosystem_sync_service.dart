import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/mobility/domain/mobility_routine.dart';
import '../../features/workout/domain/cardio_session.dart';
import '../../features/workout/domain/workout_session.dart';
import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../database/models/daily_checkin.dart';
import '../logging/app_logger.dart';
import 'health_connect_adapter.dart';

/// Resumen diario estructurado listo para importar en **Macrolab**.
class MacrolabDailyExport {
  const MacrolabDailyExport({
    required this.fecha,
    required this.tipoEntreno,
    required this.duracionMinutos,
    required this.volumenKg,
    required this.caloriasEstimadas,
    this.readinessScore,
  });

  final String fecha;
  final String tipoEntreno;
  final int duracionMinutos;
  final double volumenKg;
  final int caloriasEstimadas;
  final int? readinessScore;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'source': 'formlab',
      'schemaVersion': 1,
      'fecha': fecha,
      'tipoEntreno': tipoEntreno,
      'duracionMinutos': duracionMinutos,
      'volumenKg': double.parse(volumenKg.toStringAsFixed(1)),
      'caloriasEstimadas': caloriasEstimadas,
      'readinessScore': readinessScore,
    };
  }

  String toPrettyJson() {
    return const JsonEncoder.withIndent('  ').convert(toJsonMap());
  }
}

/// Resultado al lanzar el Deep Link post-entreno hacia **ChefLab**.
class ChefLabLaunchResult {
  const ChefLabLaunchResult({
    required this.launched,
    required this.deepLinkUri,
    required this.fallbackPrompt,
  });

  final bool launched;
  final Uri deepLinkUri;
  final String fallbackPrompt;
}

typedef ExternalUriLauncher = Future<bool> Function(Uri uri);

/// Servicio de integración del ecosistema FormLab ↔ Macrolab ↔ ChefLab.
class EcosystemSyncService {
  EcosystemSyncService({
    AppDatabase? database,
    this.healthConnectAdapter = const StubHealthConnectAdapter(),
    ExternalUriLauncher? uriLauncher,
    this._inMemoryHealthConnectEnabled,
  }) : _database = database ?? AppDatabase.instance,
       _uriLauncher = uriLauncher ?? _defaultLauncher;

  final AppDatabase _database;
  final HealthConnectAdapter healthConnectAdapter;
  final ExternalUriLauncher _uriLauncher;
  bool? _inMemoryHealthConnectEnabled;

  static Future<bool> _defaultLauncher(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ---------------------------------------------------------------------------
  // Macrolab: exportación diaria en JSON + portapapeles
  // ---------------------------------------------------------------------------

  /// Construye el resumen diario estructurado para Macrolab a partir de la BD local.
  Future<MacrolabDailyExport> buildDailyExport({
    DateTime? date,
    List<WorkoutSession>? overrideWorkouts,
    List<CardioSession>? overrideCardio,
    List<MobilityLog>? overrideMobility,
    DailyCheckin? overrideCheckin,
  }) async {
    final targetDate = date ?? DateTime.now();
    final isoDate = DailyCheckin.formatIsoDate(targetDate);

    var workouts = const <WorkoutSession>[];
    var cardio = const <CardioSession>[];
    var mobility = const <MobilityLog>[];
    DailyCheckin? checkin;

    if (overrideWorkouts != null ||
        overrideCardio != null ||
        overrideMobility != null ||
        overrideCheckin != null) {
      workouts = overrideWorkouts ?? const <WorkoutSession>[];
      cardio = overrideCardio ?? const <CardioSession>[];
      mobility = overrideMobility ?? const <MobilityLog>[];
      checkin = overrideCheckin;
    } else {
      try {
        final results = await Future.wait<Object?>(<Future<Object?>>[
          _database.getRecentWorkoutSessions(limit: 30),
          _database.getRecentCardioSessions(limit: 30),
          _database.getRecentMobilityLogs(limit: 30),
          _database.getCheckinByDate(isoDate),
        ]);
        workouts = results[0]! as List<WorkoutSession>;
        cardio = results[1]! as List<CardioSession>;
        mobility = results[2]! as List<MobilityLog>;
        checkin = results[3] as DailyCheckin?;
      } catch (e, st) {
        logAppError('EcosystemSyncService.buildDailyExport', e, st);
      }
    }

    final todayWorkouts = workouts
        .where((s) => DailyCheckin.formatIsoDate(s.endedAt) == isoDate)
        .toList(growable: false);
    final todayCardio = cardio
        .where((c) => DailyCheckin.formatIsoDate(c.createdAt) == isoDate)
        .toList(growable: false);
    final todayMobility = mobility
        .where((m) => DailyCheckin.formatIsoDate(m.completedAt) == isoDate)
        .toList(growable: false);

    final strengthMinutes = (todayWorkouts.fold<int>(
              0,
              (sum, s) => sum + s.durationSeconds,
            ) /
            60)
        .round();
    final cardioMinutes = todayCardio.fold<int>(
      0,
      (sum, c) => sum + c.durationMinutes,
    );
    final mobilityMinutes = (todayMobility.fold<int>(
              0,
              (sum, m) => sum + m.durationSeconds,
            ) /
            60)
        .round();

    final totalVolume = todayWorkouts.fold<double>(
      0,
      (sum, s) => sum + s.totalVolume,
    );
    final totalCalories = todayWorkouts.fold<int>(
          0,
          (sum, s) => sum + s.estimatedCalories,
        ) +
        todayCardio.fold<int>(
          0,
          (sum, c) => sum + c.estimatedCalories,
        );

    final String tipoEntreno;
    if (todayWorkouts.isNotEmpty && todayCardio.isNotEmpty) {
      tipoEntreno = 'fuerza_y_cardio';
    } else if (todayWorkouts.isNotEmpty) {
      tipoEntreno = 'fuerza';
    } else if (todayCardio.isNotEmpty) {
      tipoEntreno = 'cardio';
    } else if (todayMobility.isNotEmpty) {
      tipoEntreno = 'movilidad';
    } else {
      tipoEntreno = 'descanso';
    }

    return MacrolabDailyExport(
      fecha: isoDate,
      tipoEntreno: tipoEntreno,
      duracionMinutos: strengthMinutes + cardioMinutes + mobilityMinutes,
      volumenKg: totalVolume,
      caloriasEstimadas: totalCalories,
      readinessScore: checkin?.readinessScore,
    );
  }

  /// Copia el JSON estructurado al portapapeles para pegarlo o importarlo en Macrolab.
  Future<void> copyExportToClipboard(MacrolabDailyExport export) {
    return Clipboard.setData(ClipboardData(text: export.toPrettyJson()));
  }

  // ---------------------------------------------------------------------------
  // ChefLab: Deep Link post-entreno + prompt de respaldo
  // ---------------------------------------------------------------------------

  /// Construye el Deep Link `cheflab://recipes?...` con calorías quemadas.
  Uri buildChefLabPostWorkoutUri({
    required int caloriesBurned,
    String? workoutType,
  }) {
    final safeKcal = caloriesBurned > 0 ? caloriesBurned : 350;
    return Uri(
      scheme: 'cheflab',
      host: 'recipes',
      queryParameters: <String, String>{
        'filter': 'high_protein',
        'post_workout': 'true',
        'kcal_burned': '$safeKcal',
        if (workoutType != null && workoutType.trim().isNotEmpty)
          'workout_type': workoutType.trim(),
      },
    );
  }

  /// Prompt sugerido para copiar si ChefLab no está instalado en el dispositivo.
  String buildChefLabFallbackPrompt({required int caloriesBurned}) {
    final safeKcal = caloriesBurned > 0 ? caloriesBurned : 350;
    return 'Receta alta en proteína para post-entreno (~$safeKcal kcal quemadas)';
  }

  /// Intenta abrir ChefLab vía Deep Link y devuelve información de respaldo si falla.
  Future<ChefLabLaunchResult> openChefLabPostWorkout({
    required int caloriesBurned,
    String? workoutType,
  }) async {
    final uri = buildChefLabPostWorkoutUri(
      caloriesBurned: caloriesBurned,
      workoutType: workoutType,
    );
    final prompt = buildChefLabFallbackPrompt(caloriesBurned: caloriesBurned);

    var launched = false;
    try {
      launched = await _uriLauncher(uri);
    } catch (e, st) {
      logAppError('EcosystemSyncService.openChefLabPostWorkout', e, st);
      launched = false;
    }

    return ChefLabLaunchResult(
      launched: launched,
      deepLinkUri: uri,
      fallbackPrompt: prompt,
    );
  }

  Future<void> copyPromptToClipboard(String prompt) {
    return Clipboard.setData(ClipboardData(text: prompt));
  }

  // ---------------------------------------------------------------------------
  // Preferencia de preparación para Health Connect
  // ---------------------------------------------------------------------------

  Future<bool> isHealthConnectEnabled() async {
    if (_inMemoryHealthConnectEnabled != null) {
      return _inMemoryHealthConnectEnabled!;
    }
    try {
      final raw = await _database.getPreference(
        PreferenceKeys.healthConnectEnabled,
      );
      return raw == 'true';
    } catch (e, st) {
      logAppError('EcosystemSyncService.isHealthConnectEnabled', e, st);
      return false;
    }
  }

  Future<void> setHealthConnectEnabled(bool enabled) async {
    if (_inMemoryHealthConnectEnabled != null) {
      _inMemoryHealthConnectEnabled = enabled;
      return;
    }
    try {
      await _database.setPreference(
        PreferenceKeys.healthConnectEnabled,
        enabled ? 'true' : 'false',
      );
    } catch (e, st) {
      logAppError('EcosystemSyncService.setHealthConnectEnabled', e, st);
    }
  }
}
