import '../../../core/database/models/daily_checkin.dart';
import '../../mobility/domain/mobility_routine.dart';
import '../../workout/domain/cardio_session.dart';
import '../../workout/domain/exercise.dart';
import '../../workout/domain/workout_session.dart';
import 'progress_analytics.dart';

/// Servicio puro en Dart para calcular métricas, 1RM (Epley), PRs y correlaciones.
class ProgressAnalyticsService {
  const ProgressAnalyticsService();

  /// Fórmula de Epley para estimación de 1RM: `peso × (1 + reps / 30)`.
  static double estimateOneRepMax({
    required double weightKg,
    required int reps,
  }) {
    if (weightKg <= 0 || reps <= 0) {
      return 0;
    }
    if (reps == 1) {
      return weightKg;
    }
    return weightKg * (1.0 + reps / 30.0);
  }

  /// Construye todas las analíticas de la pestaña Progreso para un rango dado.
  ProgressSnapshot buildSnapshot({
    required ProgressTimeRange range,
    required List<WorkoutSession> workoutSessions,
    required List<CardioSession> cardioSessions,
    required List<DailyCheckin> checkins,
    required List<MobilityLog> mobilityLogs,
    required List<Exercise> catalog,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final cutoff = _cutoffForRange(range, referenceNow);

    final filteredWorkouts = _filterByCutoff(
      workoutSessions,
      (s) => s.endedAt,
      cutoff,
    );
    final filteredCardio = _filterByCutoff(
      cardioSessions,
      (c) => c.createdAt,
      cutoff,
    );
    final filteredCheckins = _filterCheckinsByCutoff(checkins, cutoff);
    final filteredMobility = _filterByCutoff(
      mobilityLogs,
      (m) => m.completedAt,
      cutoff,
    );

    final streak = computeCurrentStreakDays(
      workoutSessions: workoutSessions,
      cardioSessions: cardioSessions,
      checkins: checkins,
      mobilityLogs: mobilityLogs,
      now: referenceNow,
    );

    final summary = _computeSummary(
      workouts: filteredWorkouts,
      cardio: filteredCardio,
      checkins: filteredCheckins,
      mobility: filteredMobility,
      currentStreakDays: streak,
    );

    final last7Cutoff = _cutoffForRange(ProgressTimeRange.days7, referenceNow);
    final last7Summary = _computeSummary(
      workouts: _filterByCutoff(workoutSessions, (s) => s.endedAt, last7Cutoff),
      cardio: _filterByCutoff(cardioSessions, (c) => c.createdAt, last7Cutoff),
      checkins: _filterCheckinsByCutoff(checkins, last7Cutoff),
      mobility: _filterByCutoff(
        mobilityLogs,
        (m) => m.completedAt,
        last7Cutoff,
      ),
      currentStreakDays: streak,
    );

    final last30Cutoff = _cutoffForRange(
      ProgressTimeRange.days30,
      referenceNow,
    );
    final last30Summary = _computeSummary(
      workouts: _filterByCutoff(
        workoutSessions,
        (s) => s.endedAt,
        last30Cutoff,
      ),
      cardio: _filterByCutoff(cardioSessions, (c) => c.createdAt, last30Cutoff),
      checkins: _filterCheckinsByCutoff(checkins, last30Cutoff),
      mobility: _filterByCutoff(
        mobilityLogs,
        (m) => m.completedAt,
        last30Cutoff,
      ),
      currentStreakDays: streak,
    );

    final exerciseLookup = <String, Exercise>{
      for (final ex in catalog) ex.id: ex,
    };

    final weeklyVolume = _computeWeeklyVolume(filteredWorkouts);
    final muscleBreakdown = _computeMuscleBreakdown(
      workouts: filteredWorkouts,
      exerciseLookup: exerciseLookup,
    );
    final sleepCorrelation = _computeSleepPerformanceCorrelation(
      workouts: filteredWorkouts,
      checkins: checkins,
    );

    final historyCounts = <String, int>{};
    for (final session in workoutSessions) {
      final seenInSession = <String>{};
      for (final set in session.sets) {
        if (set.countsTowardEffectiveVolume &&
            seenInSession.add(set.exerciseId)) {
          historyCounts[set.exerciseId] =
              (historyCounts[set.exerciseId] ?? 0) + 1;
        }
      }
    }

    return ProgressSnapshot(
      range: range,
      summary: summary,
      last7DaysSummary: last7Summary,
      last30DaysSummary: last30Summary,
      weeklyVolume: weeklyVolume,
      muscleBreakdown: muscleBreakdown,
      sleepCorrelation: sleepCorrelation,
      exerciseHistoryCounts: Map<String, int>.unmodifiable(historyCounts),
      catalog: List<Exercise>.unmodifiable(catalog),
    );
  }

  /// Calcula la curva de progresión (peso máx, volumen, 1RM Epley) y PR de un ejercicio.
  ExerciseProgressionReport buildExerciseProgression({
    required Exercise exercise,
    required List<WorkoutSession> workoutSessions,
    required ProgressTimeRange range,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final cutoff = _cutoffForRange(range, referenceNow);

    // Orden cronológico ascendente para curvas y detección exacta de PR.
    final chronological = List<WorkoutSession>.from(workoutSessions)
      ..sort((a, b) => a.endedAt.compareTo(b.endedAt));

    ExercisePersonalRecord? allTimePr;
    final rangePoints = <ExerciseProgressPoint>[];

    for (final session in chronological) {
      // Regla crítica: las series warmup quedan excluidas de volumen, 1RM y PRs.
      final completed = session.sets
          .where(
            (s) => s.countsTowardEffectiveVolume && s.exerciseId == exercise.id,
          )
          .toList(growable: false);
      if (completed.isEmpty) {
        continue;
      }

      var maxWeight = 0.0;
      var repsAtMaxWeight = 0;
      var sessionVolume = 0.0;
      var best1Rm = 0.0;

      for (final set in completed) {
        sessionVolume += set.volume;
        final est1Rm = estimateOneRepMax(
          weightKg: set.weightKg,
          reps: set.reps,
        );
        if (est1Rm > best1Rm) {
          best1Rm = est1Rm;
        }
        if (set.weightKg > maxWeight ||
            (set.weightKg == maxWeight && set.reps > repsAtMaxWeight)) {
          maxWeight = set.weightKg;
          repsAtMaxWeight = set.reps;
        }
      }

      if (allTimePr == null ||
          best1Rm > allTimePr.bestEstimated1RmKg ||
          maxWeight > allTimePr.maxWeightKg) {
        allTimePr = ExercisePersonalRecord(
          maxWeightKg: maxWeight > (allTimePr?.maxWeightKg ?? 0)
              ? maxWeight
              : allTimePr!.maxWeightKg,
          repsAtMaxWeight: maxWeight >= (allTimePr?.maxWeightKg ?? 0)
              ? repsAtMaxWeight
              : allTimePr!.repsAtMaxWeight,
          bestEstimated1RmKg: best1Rm > (allTimePr?.bestEstimated1RmKg ?? 0)
              ? best1Rm
              : allTimePr!.bestEstimated1RmKg,
          achievedAt: session.endedAt,
        );
      }

      if (cutoff == null || !session.endedAt.isBefore(cutoff)) {
        rangePoints.add(
          ExerciseProgressPoint(
            date: session.endedAt,
            label: _formatDayMonth(session.endedAt),
            maxWeightKg: maxWeight,
            repsAtMaxWeight: repsAtMaxWeight,
            sessionVolumeKg: sessionVolume,
            estimated1RmKg: best1Rm,
          ),
        );
      }
    }

    return ExerciseProgressionReport(
      exercise: exercise,
      points: List<ExerciseProgressPoint>.unmodifiable(rangePoints),
      personalRecord: allTimePr,
    );
  }

  /// Calcula la racha actual de días consecutivos con alguna actividad registrada.
  int computeCurrentStreakDays({
    required List<WorkoutSession> workoutSessions,
    required List<CardioSession> cardioSessions,
    required List<DailyCheckin> checkins,
    required List<MobilityLog> mobilityLogs,
    DateTime? now,
  }) {
    final activeDates = <String>{
      for (final s in workoutSessions) DailyCheckin.formatIsoDate(s.endedAt),
      for (final c in cardioSessions) DailyCheckin.formatIsoDate(c.createdAt),
      for (final d in checkins) d.checkinDate,
      for (final m in mobilityLogs) DailyCheckin.formatIsoDate(m.completedAt),
    };
    if (activeDates.isEmpty) {
      return 0;
    }

    final today = now ?? DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    final todayIso = DailyCheckin.formatIsoDate(cursor);

    if (!activeDates.contains(todayIso)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!activeDates.contains(DailyCheckin.formatIsoDate(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (activeDates.contains(DailyCheckin.formatIsoDate(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  DateTime? _cutoffForRange(ProgressTimeRange range, DateTime now) {
    final days = range.days;
    if (days == null) {
      return null;
    }
    final startOfToday = DateTime(now.year, now.month, now.day);
    return startOfToday.subtract(Duration(days: days - 1));
  }

  List<T> _filterByCutoff<T>(
    List<T> items,
    DateTime Function(T item) getDate,
    DateTime? cutoff,
  ) {
    if (cutoff == null) {
      return items;
    }
    return items.where((item) => !getDate(item).isBefore(cutoff)).toList();
  }

  List<DailyCheckin> _filterCheckinsByCutoff(
    List<DailyCheckin> checkins,
    DateTime? cutoff,
  ) {
    if (cutoff == null) {
      return checkins;
    }
    final cutoffIso = DailyCheckin.formatIsoDate(cutoff);
    return checkins
        .where((c) => c.checkinDate.compareTo(cutoffIso) >= 0)
        .toList();
  }

  ConsistencySummary _computeSummary({
    required List<WorkoutSession> workouts,
    required List<CardioSession> cardio,
    required List<DailyCheckin> checkins,
    required List<MobilityLog> mobility,
    required int currentStreakDays,
  }) {
    final totalVolume = workouts.fold<double>(
      0,
      (sum, s) => sum + s.effectiveVolume,
    );
    final cardioMinutes = cardio.fold<int>(
      0,
      (sum, c) => sum + c.durationMinutes,
    );
    final mobilitySeconds = mobility.fold<int>(
      0,
      (sum, m) => sum + m.durationSeconds,
    );
    final sleepEntries = checkins
        .map((c) => c.sleepHours)
        .whereType<double>()
        .toList(growable: false);
    final avgSleep = sleepEntries.isEmpty
        ? null
        : sleepEntries.reduce((a, b) => a + b) / sleepEntries.length;

    return ConsistencySummary(
      strengthSessions: workouts.length,
      totalVolumeKg: totalVolume,
      cardioMinutes: cardioMinutes,
      mobilityMinutes: (mobilitySeconds / 60).round(),
      checkinDays: checkins.length,
      currentStreakDays: currentStreakDays,
      averageSleepHours: avgSleep,
    );
  }

  List<WeeklyVolumePoint> _computeWeeklyVolume(List<WorkoutSession> workouts) {
    if (workouts.isEmpty) {
      return const <WeeklyVolumePoint>[];
    }

    final buckets = <DateTime, _WeekAccumulator>{};
    for (final session in workouts) {
      final weekStart = _mondayOfWeek(session.endedAt);
      final acc = buckets.putIfAbsent(weekStart, _WeekAccumulator.new);
      acc.volume += session.effectiveVolume;
      acc.sessions += 1;
    }

    final sortedWeeks = buckets.keys.toList()..sort();
    // Limita a las últimas 8 semanas visibles para mantener la gráfica legible.
    final visibleWeeks = sortedWeeks.length > 8
        ? sortedWeeks.sublist(sortedWeeks.length - 8)
        : sortedWeeks;

    return visibleWeeks
        .map((weekStart) {
          final acc = buckets[weekStart]!;
          return WeeklyVolumePoint(
            weekStart: weekStart,
            label: _formatDayMonth(weekStart),
            volumeKg: acc.volume,
            sessionsCount: acc.sessions,
          );
        })
        .toList(growable: false);
  }

  List<MuscleVolumeBreakdown> _computeMuscleBreakdown({
    required List<WorkoutSession> workouts,
    required Map<String, Exercise> exerciseLookup,
  }) {
    final volumeByMuscle = <MuscleGroup, double>{};
    final setsByMuscle = <MuscleGroup, int>{};

    for (final session in workouts) {
      for (final set in session.sets) {
        if (!set.countsTowardEffectiveVolume) {
          continue;
        }
        final exercise = exerciseLookup[set.exerciseId];
        if (exercise == null) {
          continue;
        }
        final muscle = exercise.primaryMuscle;
        volumeByMuscle[muscle] = (volumeByMuscle[muscle] ?? 0) + set.volume;
        setsByMuscle[muscle] = (setsByMuscle[muscle] ?? 0) + 1;
      }
    }

    if (setsByMuscle.isEmpty) {
      return const <MuscleVolumeBreakdown>[];
    }

    final maxSets = setsByMuscle.values.reduce((a, b) => a > b ? a : b);
    final entries =
        setsByMuscle.keys.map((muscle) {
          final sets = setsByMuscle[muscle] ?? 0;
          final vol = volumeByMuscle[muscle] ?? 0;
          return MuscleVolumeBreakdown(
            muscle: muscle,
            volumeKg: vol,
            setsCount: sets,
            share: maxSets > 0 ? sets / maxSets : 0,
          );
        }).toList()..sort((a, b) {
          final volDiff = b.volumeKg.compareTo(a.volumeKg);
          if (volDiff != 0) {
            return volDiff;
          }
          return b.setsCount.compareTo(a.setsCount);
        });

    return List<MuscleVolumeBreakdown>.unmodifiable(entries);
  }

  SleepPerformanceCorrelation _computeSleepPerformanceCorrelation({
    required List<WorkoutSession> workouts,
    required List<DailyCheckin> checkins,
  }) {
    final checkinByDate = <String, DailyCheckin>{
      for (final c in checkins) c.checkinDate: c,
    };

    final readinessTotals = <ReadinessLevel, _VolumeAccumulator>{
      ReadinessLevel.optimal: _VolumeAccumulator(),
      ReadinessLevel.moderate: _VolumeAccumulator(),
      ReadinessLevel.low: _VolumeAccumulator(),
    };

    final sleepTotals = <String, _VolumeAccumulator>{
      '< 6 h': _VolumeAccumulator(),
      '6–7.5 h': _VolumeAccumulator(),
      '> 7.5 h': _VolumeAccumulator(),
    };

    var matched = 0;
    var sleepSum = 0.0;
    var sleepCount = 0;

    for (final session in workouts) {
      final isoDate = DailyCheckin.formatIsoDate(session.endedAt);
      final checkin = checkinByDate[isoDate];
      if (checkin == null) {
        continue;
      }
      matched++;

      if (readinessTotals.containsKey(checkin.readinessStatus)) {
        readinessTotals[checkin.readinessStatus]!.add(session.effectiveVolume);
      }

      final sleep = checkin.sleepHours;
      if (sleep != null) {
        sleepSum += sleep;
        sleepCount++;
        final bucketKey = sleep < 6.0
            ? '< 6 h'
            : sleep <= 7.5
            ? '6–7.5 h'
            : '> 7.5 h';
        sleepTotals[bucketKey]!.add(session.effectiveVolume);
      }
    }

    final byReadiness = <ReadinessVolumeBucket>[
      for (final entry in readinessTotals.entries)
        ReadinessVolumeBucket(
          level: entry.key,
          sessionsCount: entry.value.count,
          averageVolumeKg: entry.value.average,
        ),
    ];

    final bySleepRange = <SleepVolumeBucket>[
      for (final entry in sleepTotals.entries)
        SleepVolumeBucket(
          label: entry.key,
          sessionsCount: entry.value.count,
          averageVolumeKg: entry.value.average,
        ),
    ];

    return SleepPerformanceCorrelation(
      byReadiness: List<ReadinessVolumeBucket>.unmodifiable(byReadiness),
      bySleepRange: List<SleepVolumeBucket>.unmodifiable(bySleepRange),
      matchedSessionsCount: matched,
      averageSleepHours: sleepCount > 0 ? sleepSum / sleepCount : null,
    );
  }

  DateTime _mondayOfWeek(DateTime dt) {
    final normalized = DateTime(dt.year, dt.month, dt.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  String _formatDayMonth(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month';
  }
}

class _WeekAccumulator {
  double volume = 0;
  int sessions = 0;
}

class _VolumeAccumulator {
  double total = 0;
  int count = 0;

  void add(double value) {
    total += value;
    count++;
  }

  double get average => count > 0 ? total / count : 0;
}
