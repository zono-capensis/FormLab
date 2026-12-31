import 'dart:convert';

import '../../../core/database/models/daily_checkin.dart';
import '../../../core/units/weight_unit_formatter.dart';
import '../../mobility/domain/mobility_routine.dart';
import '../../workout/domain/cardio_session.dart';
import '../../workout/domain/exercise.dart';
import '../../workout/domain/mesocycle.dart';
import '../../workout/domain/progression_engine_service.dart';
import '../../workout/domain/routine.dart';
import '../../workout/domain/workout_session.dart';
import 'muscle_recovery_service.dart';
import 'progress_analytics_service.dart';

/// Volumen y series efectivas de un grupo muscular durante los últimos 7 días.
class WeeklyMuscleVolumeEntry {
  const WeeklyMuscleVolumeEntry({
    required this.muscle,
    required this.label,
    required this.setsCount,
    required this.volumeKg,
    required this.volumeFormatted,
    required this.sharePercent,
  });

  final MuscleGroup muscle;
  final String label;
  final int setsCount;
  final double volumeKg;
  final String volumeFormatted;
  final int sharePercent;

  Map<String, Object?> toJson() => <String, Object?>{
    'muscle': muscle.dbValue,
    'label': label,
    'effectiveSets': setsCount,
    'volume': volumeFormatted,
    'sharePercent': sharePercent,
  };
}

/// Récord personal (e1RM / carga) logrado dentro de la ventana de 7 días.
class WeeklyPersonalRecordEntry {
  const WeeklyPersonalRecordEntry({
    required this.exerciseId,
    required this.exerciseName,
    required this.bestWeightKg,
    required this.bestWeightFormatted,
    required this.bestReps,
    required this.estimated1RmKg,
    required this.estimated1RmFormatted,
    this.previousBest1RmFormatted,
  });

  final String exerciseId;
  final String exerciseName;
  final double bestWeightKg;
  final String bestWeightFormatted;
  final int bestReps;
  final double estimated1RmKg;
  final String estimated1RmFormatted;
  final String? previousBest1RmFormatted;

  Map<String, Object?> toJson() => <String, Object?>{
    'exercise': exerciseName,
    'bestSet': '$bestWeightFormatted x $bestReps',
    'estimated1Rm': estimated1RmFormatted,
    if (previousBest1RmFormatted != null)
      'previousBest1Rm': previousBest1RmFormatted,
  };
}

/// Ejercicio sin progreso o con señal de estancamiento según `ProgressionEngineService`.
class WeeklyStalledExerciseEntry {
  const WeeklyStalledExerciseEntry({
    required this.exerciseId,
    required this.exerciseName,
    required this.lastWeightFormatted,
    required this.targetRepRange,
    required this.sessionsAnalyzed,
    required this.engineAction,
    required this.reason,
  });

  final String exerciseId;
  final String exerciseName;
  final String lastWeightFormatted;
  final String targetRepRange;
  final int sessionsAnalyzed;
  final ProgressionAction engineAction;
  final String reason;

  Map<String, Object?> toJson() => <String, Object?>{
    'exercise': exerciseName,
    'lastWeight': lastWeightFormatted,
    'targetRepRange': targetRepRange,
    'sessionsAnalyzed': sessionsAnalyzed,
    'engineSignal': engineAction.name,
    'reason': reason,
  };
}

/// Resumen agregado de recuperación, sueño y fatiga muscular de los últimos 7 días.
class WeeklyRecoverySummary {
  const WeeklyRecoverySummary({
    required this.checkinsCount,
    required this.averageRecoveryPercent,
    required this.fatiguedMuscles,
    required this.recoveringMuscles,
    required this.soreMusclesReported,
    this.averageReadinessScore,
    this.averageSleepHours,
  });

  final int checkinsCount;
  final int? averageReadinessScore;
  final double? averageSleepHours;
  final int averageRecoveryPercent;
  final List<String> fatiguedMuscles;
  final List<String> recoveringMuscles;
  final List<String> soreMusclesReported;

  bool get hasCheckinData =>
      checkinsCount > 0 ||
      averageReadinessScore != null ||
      averageSleepHours != null;

  Map<String, Object?> toJson() => <String, Object?>{
    'checkinsLast7Days': checkinsCount,
    if (averageReadinessScore != null)
      'averageReadinessScore': averageReadinessScore,
    if (averageSleepHours != null)
      'averageSleepHours': double.parse(averageSleepHours!.toStringAsFixed(1)),
    'averageMuscleRecoveryPercent': averageRecoveryPercent,
    'fatiguedMuscles': fatiguedMuscles,
    'recoveringMuscles': recoveringMuscles,
    if (soreMusclesReported.isNotEmpty)
      'recentlyReportedSoreMuscles': soreMusclesReported,
  };
}

/// Resumen estructurado y anonimizado de entrenamiento de los últimos 7 días.
///
/// Por diseño de privacidad, jamás incluye fotos privadas, nombres personales,
/// correos, llaves API ni notas libres del usuario.
class WeeklyTrainingSummary {
  const WeeklyTrainingSummary({
    required this.windowStartIso,
    required this.windowEndIso,
    required this.weightUnit,
    required this.completedSessions,
    required this.totalDurationMinutes,
    required this.cardioMinutes,
    required this.mobilityMinutes,
    required this.currentStreakDays,
    required this.totalVolumeKg,
    required this.totalVolumeFormatted,
    required this.muscleDistribution,
    required this.personalRecords,
    required this.stalledExercises,
    required this.recovery,
    this.plannedSessions,
    this.mesocycleWeek,
    this.mesocycleTotalWeeks,
    this.isDeloadWeek = false,
  });

  final String windowStartIso;
  final String windowEndIso;
  final WeightUnit weightUnit;
  final int completedSessions;
  final int? plannedSessions;
  final int totalDurationMinutes;
  final int cardioMinutes;
  final int mobilityMinutes;
  final int currentStreakDays;
  final double totalVolumeKg;
  final String totalVolumeFormatted;
  final List<WeeklyMuscleVolumeEntry> muscleDistribution;
  final List<WeeklyPersonalRecordEntry> personalRecords;
  final List<WeeklyStalledExerciseEntry> stalledExercises;
  final WeeklyRecoverySummary recovery;
  final int? mesocycleWeek;
  final int? mesocycleTotalWeeks;
  final bool isDeloadWeek;

  bool get hasWorkouts => completedSessions > 0;

  String get windowLabel => '$windowStartIso → $windowEndIso';

  /// Representación JSON compacta y libre de PII lista para inspección o envío a Gemini.
  Map<String, Object?> toPromptJson() {
    return <String, Object?>{
      'window': <String, String>{
        'startDate': windowStartIso,
        'endDate': windowEndIso,
      },
      'weightUnit': weightUnit.label,
      'adherence': <String, Object?>{
        'completedStrengthSessions': completedSessions,
        if (plannedSessions != null) 'plannedStrengthSessions': plannedSessions,
        'totalStrengthDurationMinutes': totalDurationMinutes,
        'cardioMinutes': cardioMinutes,
        'mobilityMinutes': mobilityMinutes,
        'currentStreakDays': currentStreakDays,
      },
      if (mesocycleWeek != null && mesocycleTotalWeeks != null)
        'mesocycle': <String, Object?>{
          'currentWeek': mesocycleWeek,
          'totalWeeks': mesocycleTotalWeeks,
          'isDeloadWeek': isDeloadWeek,
        },
      'volume': <String, Object?>{
        'totalWeeklyVolume': totalVolumeFormatted,
        'byMuscleGroup': muscleDistribution
            .map((e) => e.toJson())
            .toList(growable: false),
      },
      'personalRecordsThisWeek': personalRecords
          .map((e) => e.toJson())
          .toList(growable: false),
      'stalledExercises': stalledExercises
          .map((e) => e.toJson())
          .toList(growable: false),
      'recovery': recovery.toJson(),
    };
  }

  /// JSON indentado para mostrar en la vista previa de transparencia ("Ver datos enviados").
  String toPrettyJson() =>
      const JsonEncoder.withIndent('  ').convert(toPromptJson());
}

/// Construye localmente un [WeeklyTrainingSummary] a partir de los datos de SQLite
/// de los últimos 7 días, integrando [ProgressionEngineService] y [MuscleRecoveryService].
class WeeklyTrainingSummaryBuilder {
  const WeeklyTrainingSummaryBuilder({
    this.analyticsService = const ProgressAnalyticsService(),
    this.recoveryService = const MuscleRecoveryService(),
    this.progressionEngine = const ProgressionEngineService(),
  });

  final ProgressAnalyticsService analyticsService;
  final MuscleRecoveryService recoveryService;
  final ProgressionEngineService progressionEngine;

  WeeklyTrainingSummary build({
    required List<WorkoutSession> workoutSessions,
    required List<CardioSession> cardioSessions,
    required List<DailyCheckin> checkins,
    required List<MobilityLog> mobilityLogs,
    required List<Exercise> catalog,
    List<Routine> routines = const <Routine>[],
    Mesocycle? activeMesocycle,
    WeightUnit weightUnit = WeightUnit.kg,
    String languageCode = 'es',
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final windowStart = referenceNow.subtract(const Duration(days: 7));
    final windowStartIso = DailyCheckin.formatIsoDate(windowStart);
    final windowEndIso = DailyCheckin.formatIsoDate(referenceNow);

    final exerciseLookup = <String, Exercise>{
      for (final ex in catalog) ex.id: ex,
    };

    // Rutina de referencia para sesiones planificadas y rangos de repeticiones.
    final primaryRoutine = routines.isNotEmpty ? routines.first : null;
    final routineExerciseConfig = <String, RoutineExercise>{};
    for (final routine in routines) {
      for (final day in routine.days) {
        for (final item in day.exercises) {
          routineExerciseConfig.putIfAbsent(item.exerciseId, () => item);
        }
      }
    }

    final weeklyWorkouts = workoutSessions
        .where(
          (s) =>
              !s.endedAt.isBefore(windowStart) &&
              !s.endedAt.isAfter(referenceNow),
        )
        .toList(growable: false);

    final weeklyCardio = cardioSessions
        .where(
          (c) =>
              !c.createdAt.isBefore(windowStart) &&
              !c.createdAt.isAfter(referenceNow),
        )
        .toList(growable: false);

    final weeklyMobility = mobilityLogs
        .where(
          (m) =>
              !m.completedAt.isBefore(windowStart) &&
              !m.completedAt.isAfter(referenceNow),
        )
        .toList(growable: false);

    final weeklyCheckins = checkins
        .where((c) {
          final parsed = DateTime.tryParse(c.checkinDate);
          if (parsed == null) {
            return false;
          }
          final dayEnd = DateTime(
            parsed.year,
            parsed.month,
            parsed.day,
            23,
            59,
            59,
          );
          return !dayEnd.isBefore(windowStart) && !parsed.isAfter(referenceNow);
        })
        .toList(growable: false);

    final totalDurationMinutes = weeklyWorkouts.fold<int>(
      0,
      (sum, s) =>
          sum + (s.durationSeconds <= 0 ? 0 : (s.durationSeconds / 60).round()),
    );
    final cardioMinutes = weeklyCardio.fold<int>(
      0,
      (sum, c) => sum + c.durationMinutes,
    );
    final mobilityMinutes = weeklyMobility.fold<int>(
      0,
      (sum, m) =>
          sum + (m.durationSeconds <= 0 ? 0 : (m.durationSeconds / 60).round()),
    );
    final totalVolumeKg = weeklyWorkouts.fold<double>(
      0.0,
      (sum, s) => sum + s.totalVolume,
    );

    final streakDays = analyticsService.computeCurrentStreakDays(
      workoutSessions: workoutSessions,
      cardioSessions: cardioSessions,
      checkins: checkins,
      mobilityLogs: mobilityLogs,
      now: referenceNow,
    );

    final muscleDistribution = _buildMuscleDistribution(
      weeklyWorkouts: weeklyWorkouts,
      exerciseLookup: exerciseLookup,
      weightUnit: weightUnit,
      languageCode: languageCode,
    );

    final personalRecords = _detectWeeklyPersonalRecords(
      allWorkouts: workoutSessions,
      windowStart: windowStart,
      referenceNow: referenceNow,
      exerciseLookup: exerciseLookup,
      weightUnit: weightUnit,
      languageCode: languageCode,
    );

    final stalledExercises = _detectStalledExercises(
      allWorkouts: workoutSessions,
      weeklyWorkouts: weeklyWorkouts,
      referenceNow: referenceNow,
      exerciseLookup: exerciseLookup,
      routineExerciseConfig: routineExerciseConfig,
      isDeloadWeek: activeMesocycle?.isDeloadWeek ?? false,
      weightUnit: weightUnit,
      languageCode: languageCode,
    );

    final recovery = _buildRecoverySummary(
      workoutSessions: workoutSessions,
      catalog: catalog,
      allCheckins: checkins,
      weeklyCheckins: weeklyCheckins,
      referenceNow: referenceNow,
      languageCode: languageCode,
    );

    final activeMeso = activeMesocycle != null && activeMesocycle.isActive
        ? activeMesocycle
        : null;

    return WeeklyTrainingSummary(
      windowStartIso: windowStartIso,
      windowEndIso: windowEndIso,
      weightUnit: weightUnit,
      completedSessions: weeklyWorkouts.length,
      plannedSessions: primaryRoutine?.daysPerWeek,
      totalDurationMinutes: totalDurationMinutes,
      cardioMinutes: cardioMinutes,
      mobilityMinutes: mobilityMinutes,
      currentStreakDays: streakDays,
      totalVolumeKg: totalVolumeKg,
      totalVolumeFormatted: WeightUnitFormatter.formatVolume(
        totalVolumeKg,
        weightUnit,
      ),
      muscleDistribution: muscleDistribution,
      personalRecords: personalRecords,
      stalledExercises: stalledExercises,
      recovery: recovery,
      mesocycleWeek: activeMeso?.currentWeek,
      mesocycleTotalWeeks: activeMeso?.totalWeeks,
      isDeloadWeek: activeMeso?.isDeloadWeek ?? false,
    );
  }

  List<WeeklyMuscleVolumeEntry> _buildMuscleDistribution({
    required List<WorkoutSession> weeklyWorkouts,
    required Map<String, Exercise> exerciseLookup,
    required WeightUnit weightUnit,
    required String languageCode,
  }) {
    final setsByMuscle = <MuscleGroup, int>{};
    final volumeByMuscle = <MuscleGroup, double>{};
    var totalSets = 0;

    for (final session in weeklyWorkouts) {
      for (final set in session.sets) {
        if (!set.countsTowardEffectiveVolume) {
          continue;
        }
        final ex = exerciseLookup[set.exerciseId];
        if (ex == null) {
          continue;
        }
        setsByMuscle[ex.primaryMuscle] =
            (setsByMuscle[ex.primaryMuscle] ?? 0) + 1;
        volumeByMuscle[ex.primaryMuscle] =
            (volumeByMuscle[ex.primaryMuscle] ?? 0.0) + set.volume;
        totalSets += 1;
      }
    }

    if (setsByMuscle.isEmpty) {
      return const <WeeklyMuscleVolumeEntry>[];
    }

    final entries =
        setsByMuscle.entries
            .map((entry) {
              final muscle = entry.key;
              final sets = entry.value;
              final volKg = volumeByMuscle[muscle] ?? 0.0;
              final sharePct = totalSets > 0
                  ? ((sets / totalSets) * 100).round()
                  : 0;
              return WeeklyMuscleVolumeEntry(
                muscle: muscle,
                label: _muscleLabel(muscle, languageCode),
                setsCount: sets,
                volumeKg: volKg,
                volumeFormatted: WeightUnitFormatter.formatVolume(
                  volKg,
                  weightUnit,
                ),
                sharePercent: sharePct,
              );
            })
            .toList(growable: false)
          ..sort((a, b) => b.setsCount.compareTo(a.setsCount));

    return List<WeeklyMuscleVolumeEntry>.unmodifiable(entries);
  }

  List<WeeklyPersonalRecordEntry> _detectWeeklyPersonalRecords({
    required List<WorkoutSession> allWorkouts,
    required DateTime windowStart,
    required DateTime referenceNow,
    required Map<String, Exercise> exerciseLookup,
    required WeightUnit weightUnit,
    required String languageCode,
  }) {
    final priorBest1Rm = <String, double>{};
    final weeklyBest = <String, ({double weightKg, int reps, double e1rm})>{};

    for (final session in allWorkouts) {
      if (session.endedAt.isAfter(referenceNow)) {
        continue;
      }
      final isInWindow = !session.endedAt.isBefore(windowStart);

      for (final set in session.sets) {
        if (!set.countsTowardEffectiveVolume ||
            set.weightKg <= 0 ||
            set.reps <= 0) {
          continue;
        }
        final e1rm = ProgressAnalyticsService.estimateOneRepMax(
          weightKg: set.weightKg,
          reps: set.reps,
        );
        if (e1rm <= 0) {
          continue;
        }

        if (!isInWindow) {
          final prev = priorBest1Rm[set.exerciseId] ?? 0.0;
          if (e1rm > prev) {
            priorBest1Rm[set.exerciseId] = e1rm;
          }
        } else {
          final current = weeklyBest[set.exerciseId];
          if (current == null || e1rm > current.e1rm) {
            weeklyBest[set.exerciseId] = (
              weightKg: set.weightKg,
              reps: set.reps,
              e1rm: e1rm,
            );
          }
        }
      }
    }

    final records = <WeeklyPersonalRecordEntry>[];
    for (final entry in weeklyBest.entries) {
      final exId = entry.key;
      final best = entry.value;
      final prior = priorBest1Rm[exId];

      // Registra PR cuando supera el mejor e1RM histórico previo por al menos 0.5 kg.
      if (prior != null && best.e1rm > prior + 0.5) {
        final ex = exerciseLookup[exId];
        records.add(
          WeeklyPersonalRecordEntry(
            exerciseId: exId,
            exerciseName: ex?.localizedName(languageCode) ?? exId,
            bestWeightKg: best.weightKg,
            bestWeightFormatted: WeightUnitFormatter.formatWithUnit(
              best.weightKg,
              weightUnit,
            ),
            bestReps: best.reps,
            estimated1RmKg: best.e1rm,
            estimated1RmFormatted: WeightUnitFormatter.formatWithUnit(
              best.e1rm,
              weightUnit,
            ),
            previousBest1RmFormatted: WeightUnitFormatter.formatWithUnit(
              prior,
              weightUnit,
            ),
          ),
        );
      }
    }

    records.sort((a, b) => b.estimated1RmKg.compareTo(a.estimated1RmKg));
    return List<WeeklyPersonalRecordEntry>.unmodifiable(records.take(6));
  }

  List<WeeklyStalledExerciseEntry> _detectStalledExercises({
    required List<WorkoutSession> allWorkouts,
    required List<WorkoutSession> weeklyWorkouts,
    required DateTime referenceNow,
    required Map<String, Exercise> exerciseLookup,
    required Map<String, RoutineExercise> routineExerciseConfig,
    required bool isDeloadWeek,
    required WeightUnit weightUnit,
    required String languageCode,
  }) {
    if (weeklyWorkouts.isEmpty) {
      return const <WeeklyStalledExerciseEntry>[];
    }

    // Solo evaluamos ejercicios realmente entrenados durante esta semana.
    final trainedThisWeekIds = <String>{};
    for (final session in weeklyWorkouts) {
      for (final set in session.sets) {
        if (set.countsTowardEffectiveVolume) {
          trainedThisWeekIds.add(set.exerciseId);
        }
      }
    }

    final sortedAll =
        allWorkouts
            .where((s) => !s.endedAt.isAfter(referenceNow))
            .toList(growable: false)
          ..sort((a, b) => b.endedAt.compareTo(a.endedAt));

    final sessionsByExercise = <String, List<List<WorkoutSet>>>{};
    for (final session in sortedAll) {
      final groupedInSession = <String, List<WorkoutSet>>{};
      for (final set in session.sets) {
        if (!set.countsTowardEffectiveVolume ||
            !trainedThisWeekIds.contains(set.exerciseId)) {
          continue;
        }
        groupedInSession
            .putIfAbsent(set.exerciseId, () => <WorkoutSet>[])
            .add(set);
      }
      for (final entry in groupedInSession.entries) {
        final history = sessionsByExercise.putIfAbsent(
          entry.key,
          () => <List<WorkoutSet>>[],
        );
        if (history.length < 4) {
          history.add(entry.value);
        }
      }
    }

    final stalled = <WeeklyStalledExerciseEntry>[];
    for (final entry in sessionsByExercise.entries) {
      final exId = entry.key;
      final recentSessionsSets = entry.value;
      if (recentSessionsSets.length < 2) {
        continue;
      }

      final ex = exerciseLookup[exId];
      final config = routineExerciseConfig[exId];
      final repMin = config?.effectiveRepMin ?? 8;
      final repMax = config?.effectiveRepMax ?? 12;
      final targetSets = config?.targetSets ?? 3;
      final incrementKg = config?.effectiveWeightIncrementKg;

      // Evaluamos el estancamiento con el motor puro (sin mascarar por deload
      // para detectar fallos consecutivos reales).
      final rec = progressionEngine.evaluate(
        recentSessionsSets: recentSessionsSets,
        targetRepMin: repMin,
        targetRepMax: repMax,
        weightIncrementKg: incrementKg,
        targetSets: targetSets,
        exercise: ex,
        isMesocycleDeloadWeek: false,
      );

      if (rec == null) {
        continue;
      }

      final isMiniDeload = rec.action == ProgressionAction.miniDeload;
      final isFlatPlateau =
          rec.action == ProgressionAction.increaseReps &&
          _hasNoImprovementAcrossRecentSessions(recentSessionsSets);

      if (!isMiniDeload && !isFlatPlateau) {
        continue;
      }

      final reason = isMiniDeload
          ? (languageCode == 'en'
                ? 'Two consecutive sessions below target reps or without progress (mini-deload suggested by ProgressionEngine).'
                : 'Dos sesiones consecutivas bajo el rango objetivo o sin progreso (mini-descarga sugerida por el motor).')
          : (languageCode == 'en'
                ? 'No load or rep improvement across recent sessions at the same working weight.'
                : 'Sin mejora de carga ni repeticiones en las últimas sesiones con el mismo peso de trabajo.');

      stalled.add(
        WeeklyStalledExerciseEntry(
          exerciseId: exId,
          exerciseName: ex?.localizedName(languageCode) ?? exId,
          lastWeightFormatted: WeightUnitFormatter.formatWithUnit(
            rec.lastWeightKg,
            weightUnit,
          ),
          targetRepRange: '$repMin-$repMax',
          sessionsAnalyzed: recentSessionsSets.length,
          engineAction: isDeloadWeek
              ? ProgressionAction.mesocycleDeload
              : rec.action,
          reason: reason,
        ),
      );
    }

    return List<WeeklyStalledExerciseEntry>.unmodifiable(stalled.take(5));
  }

  bool _hasNoImprovementAcrossRecentSessions(
    List<List<WorkoutSet>> recentSessionsSets,
  ) {
    if (recentSessionsSets.length < 2) {
      return false;
    }
    double bestE1Rm(List<WorkoutSet> sets) {
      var best = 0.0;
      for (final s in sets) {
        final v = ProgressAnalyticsService.estimateOneRepMax(
          weightKg: s.weightKg,
          reps: s.reps,
        );
        if (v > best) {
          best = v;
        }
      }
      return best;
    }

    int totalReps(List<WorkoutSet> sets) =>
        sets.fold<int>(0, (sum, s) => sum + s.reps);

    final latest = recentSessionsSets[0];
    final previous = recentSessionsSets[1];
    final latest1Rm = bestE1Rm(latest);
    final prev1Rm = bestE1Rm(previous);
    if (latest1Rm <= 0 || prev1Rm <= 0) {
      return false;
    }
    return latest1Rm <= prev1Rm + 0.1 &&
        totalReps(latest) <= totalReps(previous);
  }

  WeeklyRecoverySummary _buildRecoverySummary({
    required List<WorkoutSession> workoutSessions,
    required List<Exercise> catalog,
    required List<DailyCheckin> allCheckins,
    required List<DailyCheckin> weeklyCheckins,
    required DateTime referenceNow,
    required String languageCode,
  }) {
    final readinessScores = weeklyCheckins
        .map((c) => c.readinessScore)
        .whereType<int>()
        .toList(growable: false);
    final sleepHoursList = weeklyCheckins
        .map((c) => c.sleepHours)
        .whereType<double>()
        .toList(growable: false);

    final avgReadiness = readinessScores.isEmpty
        ? null
        : (readinessScores.reduce((a, b) => a + b) / readinessScores.length)
              .round();
    final avgSleep = sleepHoursList.isEmpty
        ? null
        : sleepHoursList.reduce((a, b) => a + b) / sleepHoursList.length;

    final bodyReport = recoveryService.calculate(
      workoutSessions: workoutSessions,
      catalog: catalog,
      recentCheckins: allCheckins,
      now: referenceNow,
    );

    final states = bodyReport.statesByZone.values.toList(growable: false);
    final avgRecovery = states.isEmpty
        ? 100
        : (states.fold<int>(0, (sum, s) => sum + s.recoveryPercent) /
                  states.length)
              .round();

    final fatigued = states
        .where((s) => s.status == MuscleRecoveryStatus.fatigued)
        .map((s) => _zoneLabel(s.zone, languageCode))
        .toList(growable: false);
    final recovering = states
        .where((s) => s.status == MuscleRecoveryStatus.recovering)
        .map((s) => _zoneLabel(s.zone, languageCode))
        .toList(growable: false);
    final sore = states
        .where((s) => s.isReportedSore)
        .map((s) => _zoneLabel(s.zone, languageCode))
        .toList(growable: false);

    return WeeklyRecoverySummary(
      checkinsCount: weeklyCheckins.length,
      averageReadinessScore: avgReadiness,
      averageSleepHours: avgSleep,
      averageRecoveryPercent: avgRecovery,
      fatiguedMuscles: List<String>.unmodifiable(fatigued),
      recoveringMuscles: List<String>.unmodifiable(recovering),
      soreMusclesReported: List<String>.unmodifiable(sore),
    );
  }

  String _muscleLabel(MuscleGroup muscle, String languageCode) {
    if (languageCode == 'en') {
      return switch (muscle) {
        MuscleGroup.chest => 'Chest',
        MuscleGroup.back => 'Back',
        MuscleGroup.shoulders => 'Shoulders',
        MuscleGroup.quads => 'Quads',
        MuscleGroup.hamstringsGlutes => 'Hamstrings & Glutes',
        MuscleGroup.biceps => 'Biceps',
        MuscleGroup.triceps => 'Triceps',
        MuscleGroup.core => 'Core',
      };
    }
    return muscle.label;
  }

  String _zoneLabel(BodyMuscleZone zone, String languageCode) {
    if (languageCode == 'en') {
      return switch (zone) {
        BodyMuscleZone.chest => 'Chest',
        BodyMuscleZone.back => 'Back',
        BodyMuscleZone.shoulders => 'Shoulders',
        BodyMuscleZone.biceps => 'Biceps',
        BodyMuscleZone.triceps => 'Triceps',
        BodyMuscleZone.forearms => 'Forearms',
        BodyMuscleZone.core => 'Core',
        BodyMuscleZone.quads => 'Quads',
        BodyMuscleZone.hamstrings => 'Hamstrings',
        BodyMuscleZone.glutes => 'Glutes',
        BodyMuscleZone.calves => 'Calves',
      };
    }
    return switch (zone) {
      BodyMuscleZone.chest => 'Pecho',
      BodyMuscleZone.back => 'Espalda',
      BodyMuscleZone.shoulders => 'Hombros',
      BodyMuscleZone.biceps => 'Bíceps',
      BodyMuscleZone.triceps => 'Tríceps',
      BodyMuscleZone.forearms => 'Antebrazos',
      BodyMuscleZone.core => 'Core',
      BodyMuscleZone.quads => 'Cuádriceps',
      BodyMuscleZone.hamstrings => 'Isquios',
      BodyMuscleZone.glutes => 'Glúteos',
      BodyMuscleZone.calves => 'Gemelos',
    };
  }
}
