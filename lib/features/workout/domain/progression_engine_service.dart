import 'exercise.dart';
import 'routine.dart';
import 'workout_session.dart';

/// Acción sugerida por el motor de doble progresión y autorregulación RIR/RPE.
enum ProgressionAction {
  /// Todas las series efectivas alcanzaron `targetRepMax` con RIR ≥ 1 → subir carga.
  increaseWeight,

  /// Dentro del rango objetivo → mantener carga y buscar +1 rep.
  increaseReps,

  /// 2 sesiones consecutivas fallando objetivo (`< targetRepMin` o RIR 0 sin progreso).
  miniDeload,

  /// Semana de descarga activa en el mesociclo → reducir carga y volumen.
  mesocycleDeload,
}

/// Recomendación exacta calculada para un ejercicio en la sesión de hoy.
class ProgressionRecommendation {
  const ProgressionRecommendation({
    required this.action,
    required this.recommendedWeightKg,
    required this.recommendedReps,
    required this.recommendedSetsDelta,
    required this.lastWeightKg,
    required this.weightIncrementKg,
    required this.targetRepMin,
    required this.targetRepMax,
    this.isDeloadAdjusted = false,
  });

  final ProgressionAction action;
  final double recommendedWeightKg;
  final int recommendedReps;

  /// Cambio sugerido en series efectivas (`0`, `-1`, `-2`).
  final int recommendedSetsDelta;
  final double lastWeightKg;
  final double weightIncrementKg;
  final int targetRepMin;
  final int targetRepMax;
  final bool isDeloadAdjusted;
}

/// Motor puro en Dart para doble progresión automática, autorregulación RIR/RPE
/// y ajuste por semana de descarga de mesociclo.
///
/// Regla estricta: las series marcadas como [WorkoutSetType.warmup] siempre son
/// excluidas antes de evaluar rendimiento, progresión o estancamiento.
class ProgressionEngineService {
  const ProgressionEngineService();

  /// Evalúa las sesiones previas de un ejercicio ([recentSessionsSets], ordenadas
  /// de la más reciente a la más antigua) y devuelve la recomendación para hoy.
  ProgressionRecommendation? evaluate({
    required List<List<WorkoutSet>> recentSessionsSets,
    required int targetRepMin,
    required int targetRepMax,
    double? weightIncrementKg,
    int targetSets = 3,
    Exercise? exercise,
    bool isMesocycleDeloadWeek = false,
  }) {
    final repMin = targetRepMin > 0 ? targetRepMin : 8;
    final repMax = targetRepMax >= repMin ? targetRepMax : repMin;
    final increment = (weightIncrementKg != null && weightIncrementKg > 0)
        ? weightIncrementKg
        : RoutineExercise.defaultWeightIncrementFor(exercise);

    // Filtra estrictamente solo series completadas efectivas (excluye warmup).
    final workingSessions = <List<WorkoutSet>>[];
    for (final sessionSets in recentSessionsSets) {
      final effective = sessionSets
          .where((s) => s.countsTowardEffectiveVolume)
          .toList(growable: false);
      if (effective.isNotEmpty) {
        workingSessions.add(effective);
      }
    }

    if (workingSessions.isEmpty) {
      return null;
    }

    final latest = workingSessions.first;
    final lastWeightKg = _dominantWorkingWeight(latest);
    final minRepsLatest = latest
        .map((s) => s.reps)
        .reduce((a, b) => a < b ? a : b);
    final maxRepsLatest = latest
        .map((s) => s.reps)
        .reduce((a, b) => a > b ? a : b);

    // 1. Semana de descarga del mesociclo: prioriza disipación de fatiga (-12.5% carga, -1/-2 series).
    if (isMesocycleDeloadWeek) {
      final deloadWeight = _roundToStep(lastWeightKg * 0.875, 1.25);
      final setsDelta = targetSets >= 4 ? -2 : -1;
      return ProgressionRecommendation(
        action: ProgressionAction.mesocycleDeload,
        recommendedWeightKg: deloadWeight,
        recommendedReps: repMin,
        recommendedSetsDelta: setsDelta,
        lastWeightKg: lastWeightKg,
        weightIncrementKg: increment,
        targetRepMin: repMin,
        targetRepMax: repMax,
        isDeloadAdjusted: true,
      );
    }

    // 2. Alerta de estancamiento / mini-descarga tras 2 sesiones consecutivas fallidas.
    if (workingSessions.length >= 2 &&
        _hasTwoConsecutiveFailedSessions(
          latest: workingSessions[0],
          previous: workingSessions[1],
          older: workingSessions.length >= 3 ? workingSessions[2] : null,
          repMin: repMin,
        )) {
      final miniDeloadWeight = _roundToStep(lastWeightKg * 0.90, 1.25);
      return ProgressionRecommendation(
        action: ProgressionAction.miniDeload,
        recommendedWeightKg: miniDeloadWeight,
        recommendedReps: repMin,
        recommendedSetsDelta: -1,
        lastWeightKg: lastWeightKg,
        weightIncrementKg: increment,
        targetRepMin: repMin,
        targetRepMax: repMax,
        isDeloadAdjusted: true,
      );
    }

    // 3. Doble progresión (Subir peso): todas las series efectivas alcanzaron repMax con RIR >= 1.
    final allHitRepMax = latest.every((s) => s.reps >= repMax);
    final rirSupportsLoadIncrease = latest.every((s) {
      final rir = s.effectiveRir;
      return rir == null || rir >= 1;
    });

    if (allHitRepMax && rirSupportsLoadIncrease) {
      final nextWeight = double.parse(
        (lastWeightKg + increment).toStringAsFixed(2),
      );
      return ProgressionRecommendation(
        action: ProgressionAction.increaseWeight,
        recommendedWeightKg: nextWeight,
        recommendedReps: repMin,
        recommendedSetsDelta: 0,
        lastWeightKg: lastWeightKg,
        weightIncrementKg: increment,
        targetRepMin: repMin,
        targetRepMax: repMax,
      );
    }

    // 4. Subir repeticiones: mantener peso y apuntar a +1 rep (dentro de [repMin, repMax]).
    final nextTargetReps = minRepsLatest < repMin
        ? repMin
        : (minRepsLatest < repMax
              ? minRepsLatest + 1
              : (maxRepsLatest < repMax ? maxRepsLatest + 1 : repMax));

    return ProgressionRecommendation(
      action: ProgressionAction.increaseReps,
      recommendedWeightKg: lastWeightKg,
      recommendedReps: nextTargetReps,
      recommendedSetsDelta: 0,
      lastWeightKg: lastWeightKg,
      weightIncrementKg: increment,
      targetRepMin: repMin,
      targetRepMax: repMax,
    );
  }

  bool _hasTwoConsecutiveFailedSessions({
    required List<WorkoutSet> latest,
    required List<WorkoutSet> previous,
    List<WorkoutSet>? older,
    required int repMin,
  }) {
    final latestFailed = _isSessionFailedOrStalled(
      session: latest,
      baseline: previous,
      repMin: repMin,
    );
    if (!latestFailed) {
      return false;
    }
    return _isSessionFailedOrStalled(
      session: previous,
      baseline: older,
      repMin: repMin,
    );
  }

  bool _isSessionFailedOrStalled({
    required List<WorkoutSet> session,
    required List<WorkoutSet>? baseline,
    required int repMin,
  }) {
    // Fallo directo por debajo del mínimo de repeticiones objetivo.
    if (session.any((s) => s.reps < repMin)) {
      return true;
    }

    // RIR 0 (al fallo) sin progreso en peso ni volumen respecto a la sesión anterior.
    final hitFailureRir = session.any((s) => s.effectiveRir == 0);
    if (!hitFailureRir) {
      return false;
    }
    if (baseline == null || baseline.isEmpty) {
      // Si la sesión anterior tampoco alcanzó progreso y estuvo a RIR 0 sin histórico previo.
      return session.every((s) => s.effectiveRir == 0);
    }

    final currentMaxWeight = _dominantWorkingWeight(session);
    final baselineMaxWeight = _dominantWorkingWeight(baseline);
    final currentTotalReps = session.fold<int>(0, (sum, s) => sum + s.reps);
    final baselineTotalReps = baseline.fold<int>(0, (sum, s) => sum + s.reps);

    final progressed =
        currentMaxWeight > baselineMaxWeight ||
        (currentMaxWeight == baselineMaxWeight &&
            currentTotalReps > baselineTotalReps);
    return !progressed;
  }

  double _dominantWorkingWeight(List<WorkoutSet> sets) {
    return sets.map((s) => s.weightKg).reduce((a, b) => a > b ? a : b);
  }

  double _roundToStep(double value, double step) {
    if (value <= 0) {
      return 0;
    }
    final rounded = (value / step).round() * step;
    return double.parse(rounded.toStringAsFixed(2));
  }
}
