import '../../../core/database/models/daily_checkin.dart';
import '../../workout/domain/exercise.dart';
import '../../workout/domain/workout_session.dart';

/// Zonas musculares anatómicas mostradas en el mapa corporal interactivo.
enum BodyMuscleZone {
  chest('chest', MuscleGroup.chest),
  back('back', MuscleGroup.back),
  shoulders('shoulders', MuscleGroup.shoulders),
  biceps('biceps', MuscleGroup.biceps),
  triceps('triceps', MuscleGroup.triceps),
  forearms('forearms', MuscleGroup.biceps),
  core('core', MuscleGroup.core),
  quads('quads', MuscleGroup.quads),
  hamstrings('hamstrings', MuscleGroup.hamstringsGlutes),
  glutes('glutes', MuscleGroup.hamstringsGlutes),
  calves('calves', MuscleGroup.quads);

  const BodyMuscleZone(this.key, this.catalogMuscleGroup);

  final String key;
  final MuscleGroup catalogMuscleGroup;
}

/// Estado semántico de recuperación muscular.
enum MuscleRecoveryStatus {
  /// 80–100%: fresco y listo para entrenar.
  fresh,

  /// 40–79%: en recuperación parcial.
  recovering,

  /// < 40%: fatigado / prioridad descanso.
  fatigued;

  static MuscleRecoveryStatus fromPercent(int percent) {
    if (percent >= 80) {
      return MuscleRecoveryStatus.fresh;
    }
    if (percent >= 40) {
      return MuscleRecoveryStatus.recovering;
    }
    return MuscleRecoveryStatus.fatigued;
  }
}

/// Estado detallado de recuperación para una zona muscular específica.
class MuscleRecoveryState {
  const MuscleRecoveryState({
    required this.zone,
    required this.recoveryPercent,
    required this.status,
    required this.weeklyEffectiveSets,
    this.lastTrainedAt,
    this.isReportedSore = false,
  });

  final BodyMuscleZone zone;
  final int recoveryPercent;
  final MuscleRecoveryStatus status;
  final int weeklyEffectiveSets;
  final DateTime? lastTrainedAt;
  final bool isReportedSore;
}

/// Mapa completo de recuperación muscular para las 11 zonas anatómicas.
class BodyRecoveryReport {
  const BodyRecoveryReport({
    required this.statesByZone,
    required this.generatedAt,
  });

  final Map<BodyMuscleZone, MuscleRecoveryState> statesByZone;
  final DateTime generatedAt;

  MuscleRecoveryState stateFor(BodyMuscleZone zone) {
    return statesByZone[zone] ??
        MuscleRecoveryState(
          zone: zone,
          recoveryPercent: 100,
          status: MuscleRecoveryStatus.fresh,
          weeklyEffectiveSets: 0,
        );
  }

  int get fatiguedCount => statesByZone.values
      .where((s) => s.status == MuscleRecoveryStatus.fatigued)
      .length;

  int get recoveringCount => statesByZone.values
      .where((s) => s.status == MuscleRecoveryStatus.recovering)
      .length;

  int get freshCount => statesByZone.values
      .where((s) => s.status == MuscleRecoveryStatus.fresh)
      .length;
}

/// Servicio puro en Dart para estimar recuperación muscular (0–100%) en 72–96 h.
///
/// Pondera series efectivas (excluyendo estrictamente `warmup`), esfuerzo RIR/RPE,
/// tiempo transcurrido desde la última sesión y dolor reportado en el check-in matutino.
class MuscleRecoveryService {
  const MuscleRecoveryService();

  static const double fatigueWindowHours = 96.0;
  static const double baseFatiguePerSet = 14.0;
  static const double secondaryMuscleFactor = 0.4;
  static const double sorenessFatiguePenalty = 30.0;

  BodyRecoveryReport calculate({
    required List<WorkoutSession> workoutSessions,
    required List<Exercise> catalog,
    List<DailyCheckin> recentCheckins = const <DailyCheckin>[],
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final exerciseLookup = <String, Exercise>{
      for (final ex in catalog) ex.id: ex,
    };

    final fatigueByZone = <BodyMuscleZone, double>{
      for (final zone in BodyMuscleZone.values) zone: 0.0,
    };
    final weeklySetsByZone = <BodyMuscleZone, int>{
      for (final zone in BodyMuscleZone.values) zone: 0,
    };
    final lastTrainedByZone = <BodyMuscleZone, DateTime>{};

    final sevenDaysAgo = referenceNow.subtract(const Duration(days: 7));

    for (final session in workoutSessions) {
      final sessionEnd = session.endedAt;
      if (sessionEnd.isAfter(referenceNow)) {
        continue;
      }
      final hoursSince = referenceNow.difference(sessionEnd).inMinutes / 60.0;
      final in7Days = !sessionEnd.isBefore(sevenDaysAgo);
      final inFatigueWindow =
          hoursSince >= 0 && hoursSince <= fatigueWindowHours;

      for (final set in session.sets) {
        // Regla crítica: las series warmup nunca suman fatiga ni series efectivas.
        if (!set.countsTowardEffectiveVolume) {
          continue;
        }
        final exercise = exerciseLookup[set.exerciseId];
        if (exercise == null) {
          continue;
        }

        final primaryZones = _primaryZonesFor(exercise);
        final secondaryZones = _secondaryZonesFor(exercise)
            .where((z) => !primaryZones.contains(z))
            .toList(growable: false);

        for (final zone in primaryZones) {
          if (in7Days) {
            weeklySetsByZone[zone] = (weeklySetsByZone[zone] ?? 0) + 1;
          }
          final prev = lastTrainedByZone[zone];
          if (prev == null || sessionEnd.isAfter(prev)) {
            lastTrainedByZone[zone] = sessionEnd;
          }
        }

        if (!inFatigueWindow) {
          continue;
        }

        final timeDecay = (1.0 - (hoursSince / fatigueWindowHours)).clamp(
          0.0,
          1.0,
        );
        final effortMultiplier = _effortMultiplierFor(set);
        final setFatigue = baseFatiguePerSet * effortMultiplier * timeDecay;

        for (final zone in primaryZones) {
          fatigueByZone[zone] = (fatigueByZone[zone] ?? 0.0) + setFatigue;
        }
        for (final zone in secondaryZones) {
          fatigueByZone[zone] =
              (fatigueByZone[zone] ?? 0.0) + setFatigue * secondaryMuscleFactor;
        }
      }
    }

    // Refleja músculos adoloridos reportados en el check-in reciente (últimas 36 h).
    final soreZones = _extractRecentSoreZones(recentCheckins, referenceNow);
    for (final zone in soreZones) {
      fatigueByZone[zone] =
          (fatigueByZone[zone] ?? 0.0) + sorenessFatiguePenalty;
    }

    final states = <BodyMuscleZone, MuscleRecoveryState>{};
    for (final zone in BodyMuscleZone.values) {
      final rawFatigue = fatigueByZone[zone] ?? 0.0;
      final recoveryPercent = (100.0 - rawFatigue).round().clamp(0, 100);
      states[zone] = MuscleRecoveryState(
        zone: zone,
        recoveryPercent: recoveryPercent,
        status: MuscleRecoveryStatus.fromPercent(recoveryPercent),
        weeklyEffectiveSets: weeklySetsByZone[zone] ?? 0,
        lastTrainedAt: lastTrainedByZone[zone],
        isReportedSore: soreZones.contains(zone),
      );
    }

    return BodyRecoveryReport(
      statesByZone: Map<BodyMuscleZone, MuscleRecoveryState>.unmodifiable(
        states,
      ),
      generatedAt: referenceNow,
    );
  }

  double _effortMultiplierFor(WorkoutSet set) {
    final rir = set.effectiveRir;
    if (rir == null) {
      return set.setType == WorkoutSetType.failure ? 1.3 : 1.0;
    }
    return switch (rir) {
      0 => 1.35,
      1 => 1.15,
      2 => 1.0,
      3 => 0.85,
      _ => 0.75,
    };
  }

  List<BodyMuscleZone> _primaryZonesFor(Exercise exercise) {
    switch (exercise.primaryMuscle) {
      case MuscleGroup.chest:
        return const <BodyMuscleZone>[BodyMuscleZone.chest];
      case MuscleGroup.back:
        return const <BodyMuscleZone>[BodyMuscleZone.back];
      case MuscleGroup.shoulders:
        return const <BodyMuscleZone>[BodyMuscleZone.shoulders];
      case MuscleGroup.biceps:
        return const <BodyMuscleZone>[BodyMuscleZone.biceps];
      case MuscleGroup.triceps:
        return const <BodyMuscleZone>[BodyMuscleZone.triceps];
      case MuscleGroup.quads:
        return const <BodyMuscleZone>[BodyMuscleZone.quads];
      case MuscleGroup.core:
        return const <BodyMuscleZone>[BodyMuscleZone.core];
      case MuscleGroup.hamstringsGlutes:
        final id = exercise.id.toLowerCase();
        if (id.contains('glute') || id.contains('hip_thrust')) {
          return const <BodyMuscleZone>[BodyMuscleZone.glutes];
        }
        if (id.contains('leg_curl')) {
          return const <BodyMuscleZone>[BodyMuscleZone.hamstrings];
        }
        return const <BodyMuscleZone>[
          BodyMuscleZone.hamstrings,
          BodyMuscleZone.glutes,
        ];
    }
  }

  List<BodyMuscleZone> _secondaryZonesFor(Exercise exercise) {
    final zones = <BodyMuscleZone>{};
    for (final raw in exercise.secondaryMuscles) {
      final norm = raw.toLowerCase();
      if (norm.contains('pecho') || norm.contains('pectoral')) {
        zones.add(BodyMuscleZone.chest);
      }
      if (norm.contains('espalda') ||
          norm.contains('dorsal') ||
          norm.contains('romboide') ||
          norm.contains('trapecio') ||
          norm.contains('erector')) {
        zones.add(BodyMuscleZone.back);
      }
      if (norm.contains('hombro') || norm.contains('deltoid')) {
        zones.add(BodyMuscleZone.shoulders);
      }
      if (norm.contains('bícep') ||
          norm.contains('bicep') ||
          norm.contains('braquial')) {
        zones.add(BodyMuscleZone.biceps);
      }
      if (norm.contains('trícep') || norm.contains('tricep')) {
        zones.add(BodyMuscleZone.triceps);
      }
      if (norm.contains('antebrazo') || norm.contains('braquiorradial')) {
        zones.add(BodyMuscleZone.forearms);
      }
      if (norm.contains('core') ||
          norm.contains('oblicuo') ||
          norm.contains('abdom')) {
        zones.add(BodyMuscleZone.core);
      }
      if (norm.contains('cuádricep') || norm.contains('cuadricep')) {
        zones.add(BodyMuscleZone.quads);
      }
      if (norm.contains('isquio') || norm.contains('femoral')) {
        zones.add(BodyMuscleZone.hamstrings);
      }
      if (norm.contains('glúteo') || norm.contains('gluteo')) {
        zones.add(BodyMuscleZone.glutes);
      }
      if (norm.contains('gemelo') || norm.contains('pantorrilla')) {
        zones.add(BodyMuscleZone.calves);
      }
    }
    return zones.toList(growable: false);
  }

  Set<BodyMuscleZone> _extractRecentSoreZones(
    List<DailyCheckin> checkins,
    DateTime now,
  ) {
    if (checkins.isEmpty) {
      return const <BodyMuscleZone>{};
    }

    final todayIso = DailyCheckin.formatIsoDate(now);
    final yesterdayIso = DailyCheckin.formatIsoDate(
      now.subtract(const Duration(days: 1)),
    );

    final sorted = List<DailyCheckin>.from(checkins)
      ..sort((a, b) => b.checkinDate.compareTo(a.checkinDate));

    final latest = sorted.first;
    if (latest.checkinDate != todayIso && latest.checkinDate != yesterdayIso) {
      return const <BodyMuscleZone>{};
    }

    final zones = <BodyMuscleZone>{};
    for (final raw in latest.soreMuscles) {
      final norm = raw.toLowerCase();
      if (norm.contains('pecho')) {
        zones.add(BodyMuscleZone.chest);
      } else if (norm.contains('cuello') ||
          norm.contains('espalda') ||
          norm.contains('lumbar')) {
        zones.add(BodyMuscleZone.back);
      } else if (norm.contains('hombro')) {
        zones.add(BodyMuscleZone.shoulders);
      } else if (norm.contains('cuádricep') || norm.contains('cuadricep')) {
        zones.add(BodyMuscleZone.quads);
      } else if (norm.contains('femoral') ||
          norm.contains('glúteo') ||
          norm.contains('gluteo')) {
        zones.add(BodyMuscleZone.hamstrings);
        zones.add(BodyMuscleZone.glutes);
      } else if (norm.contains('brazo') || norm.contains('muñeca')) {
        zones.add(BodyMuscleZone.biceps);
        zones.add(BodyMuscleZone.triceps);
        zones.add(BodyMuscleZone.forearms);
      } else if (norm.contains('core') || norm.contains('abdom')) {
        zones.add(BodyMuscleZone.core);
      } else if (norm.contains('gemelo')) {
        zones.add(BodyMuscleZone.calves);
      }
    }
    return zones;
  }
}
