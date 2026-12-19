import '../../../core/database/models/daily_checkin.dart';
import '../../workout/domain/exercise.dart';

/// Filtros de ventana temporal disponibles en la pestaña Progreso.
enum ProgressTimeRange {
  days7('7D', 7),
  days30('30D', 30),
  days90('90D', 90),
  all('Todo', null);

  const ProgressTimeRange(this.label, this.days);

  final String label;
  final int? days;
}

/// Punto agregado de volumen levantado por semana calendario.
class WeeklyVolumePoint {
  const WeeklyVolumePoint({
    required this.weekStart,
    required this.label,
    required this.volumeKg,
    required this.sessionsCount,
  });

  final DateTime weekStart;
  final String label;
  final double volumeKg;
  final int sessionsCount;
}

/// Desglose de volumen y series efectivas por grupo muscular principal.
class MuscleVolumeBreakdown {
  const MuscleVolumeBreakdown({
    required this.muscle,
    required this.volumeKg,
    required this.setsCount,
    required this.share,
  });

  final MuscleGroup muscle;
  final double volumeKg;
  final int setsCount;

  /// Proporción relativa (`0.0..1.0`) respecto al grupo muscular máximo.
  final double share;
}

/// Punto cronológico de progreso para un ejercicio específico.
class ExerciseProgressPoint {
  const ExerciseProgressPoint({
    required this.date,
    required this.label,
    required this.maxWeightKg,
    required this.repsAtMaxWeight,
    required this.sessionVolumeKg,
    required this.estimated1RmKg,
  });

  final DateTime date;
  final String label;
  final double maxWeightKg;
  final int repsAtMaxWeight;
  final double sessionVolumeKg;
  final double estimated1RmKg;
}

/// Récord personal (PR) detectado automáticamente para un ejercicio.
class ExercisePersonalRecord {
  const ExercisePersonalRecord({
    required this.maxWeightKg,
    required this.repsAtMaxWeight,
    required this.bestEstimated1RmKg,
    required this.achievedAt,
  });

  final double maxWeightKg;
  final int repsAtMaxWeight;
  final double bestEstimated1RmKg;
  final DateTime achievedAt;
}

/// Reporte completo de progresión y PR de un ejercicio seleccionado.
class ExerciseProgressionReport {
  const ExerciseProgressionReport({
    required this.exercise,
    required this.points,
    this.personalRecord,
  });

  final Exercise exercise;
  final List<ExerciseProgressPoint> points;
  final ExercisePersonalRecord? personalRecord;

  bool get hasCurve => points.length >= 2;
}

/// Resumen de actividad y consistencia en una ventana temporal.
class ConsistencySummary {
  const ConsistencySummary({
    required this.strengthSessions,
    required this.totalVolumeKg,
    required this.cardioMinutes,
    required this.mobilityMinutes,
    required this.checkinDays,
    required this.currentStreakDays,
    this.averageSleepHours,
  });

  final int strengthSessions;
  final double totalVolumeKg;
  final int cardioMinutes;
  final int mobilityMinutes;
  final int checkinDays;
  final int currentStreakDays;
  final double? averageSleepHours;
}

/// Volumen promedio de sesiones según el estado de readiness del día.
class ReadinessVolumeBucket {
  const ReadinessVolumeBucket({
    required this.level,
    required this.sessionsCount,
    required this.averageVolumeKg,
  });

  final ReadinessLevel level;
  final int sessionsCount;
  final double averageVolumeKg;
}

/// Volumen promedio de sesiones según rango de horas de sueño del día.
class SleepVolumeBucket {
  const SleepVolumeBucket({
    required this.label,
    required this.sessionsCount,
    required this.averageVolumeKg,
  });

  final String label;
  final int sessionsCount;
  final double averageVolumeKg;
}

/// Correlación cruzada entre sueño / readiness diario y volumen levantado.
class SleepPerformanceCorrelation {
  const SleepPerformanceCorrelation({
    required this.byReadiness,
    required this.bySleepRange,
    required this.matchedSessionsCount,
    this.averageSleepHours,
  });

  final List<ReadinessVolumeBucket> byReadiness;
  final List<SleepVolumeBucket> bySleepRange;
  final int matchedSessionsCount;
  final double? averageSleepHours;
}

/// Fotografía completa de analíticas para renderizar la pestaña Progreso.
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.range,
    required this.summary,
    required this.last7DaysSummary,
    required this.last30DaysSummary,
    required this.weeklyVolume,
    required this.muscleBreakdown,
    required this.sleepCorrelation,
    required this.exerciseHistoryCounts,
    required this.catalog,
  });

  final ProgressTimeRange range;
  final ConsistencySummary summary;
  final ConsistencySummary last7DaysSummary;
  final ConsistencySummary last30DaysSummary;
  final List<WeeklyVolumePoint> weeklyVolume;
  final List<MuscleVolumeBreakdown> muscleBreakdown;
  final SleepPerformanceCorrelation sleepCorrelation;
  final Map<String, int> exerciseHistoryCounts;
  final List<Exercise> catalog;
}
