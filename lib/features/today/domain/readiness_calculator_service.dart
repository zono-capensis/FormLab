import '../../../core/database/models/daily_checkin.dart';

/// Resultado calculado del semáforo de recuperación diario.
class ReadinessAssessment {
  const ReadinessAssessment({
    required this.score,
    required this.level,
    required this.headline,
    required this.recommendation,
  });

  /// Puntaje entre 0 y 100.
  final int score;
  final ReadinessLevel level;
  final String headline;
  final String recommendation;
}

/// Servicio puro en Dart para calcular el puntaje y estado de readiness (0–100).
///
/// Combina:
/// - Horas de sueño (hasta 35 pts)
/// - Calidad del sueño 1–5 (hasta 20 pts)
/// - Energía percibida 1–5 (hasta 25 pts)
/// - Estrés percibido inverso 1–5 (hasta 20 pts)
/// - Penalización por músculos adoloridos (-3 pts por zona, máximo -12 pts)
class ReadinessCalculatorService {
  const ReadinessCalculatorService();

  static const List<String> commonSoreMuscleOptions = <String>[
    'Cuello / Espalda alta',
    'Zona lumbar',
    'Pecho',
    'Hombros',
    'Cuádriceps',
    'Femoral / Glúteo',
    'Brazos / Muñecas',
  ];

  ReadinessAssessment calculate({
    required double sleepHours,
    required int sleepQuality,
    required int energyLevel,
    required int stressLevel,
    List<String> soreMuscles = const <String>[],
    double? restingHeartRateBpm,
    double? hrvRmssdMs,
  }) {
    final hoursScore = _scoreSleepHours(sleepHours);
    final qualityScore = ((sleepQuality.clamp(1, 5) - 1) / 4.0) * 20.0;
    final energyScore = ((energyLevel.clamp(1, 5) - 1) / 4.0) * 25.0;
    final stressScore = ((5 - stressLevel.clamp(1, 5)) / 4.0) * 20.0;
    final sorenessPenalty = (soreMuscles.length * 3).clamp(0, 12).toDouble();
    final biometricAdjustment = _biometricAdjustment(
      restingHeartRateBpm: restingHeartRateBpm,
      hrvRmssdMs: hrvRmssdMs,
    );

    final rawScore =
        hoursScore +
        qualityScore +
        energyScore +
        stressScore -
        sorenessPenalty +
        biometricAdjustment;
    final score = rawScore.round().clamp(0, 100);

    return classifyScore(score);
  }

  /// Ajuste fisiológico acotado (±8 pts) cuando existen RHR y/o HRV desde Health Connect.
  double _biometricAdjustment({
    double? restingHeartRateBpm,
    double? hrvRmssdMs,
  }) {
    var delta = 0.0;
    if (hrvRmssdMs != null && hrvRmssdMs > 0) {
      if (hrvRmssdMs >= 65) {
        delta += 5.0;
      } else if (hrvRmssdMs >= 45) {
        delta += 2.0;
      } else if (hrvRmssdMs <= 30) {
        delta -= 5.0;
      }
    }
    if (restingHeartRateBpm != null && restingHeartRateBpm > 0) {
      if (restingHeartRateBpm <= 58) {
        delta += 3.0;
      } else if (restingHeartRateBpm >= 75) {
        delta -= 4.0;
      }
    }
    return delta.clamp(-8.0, 8.0);
  }

  ReadinessAssessment classifyScore(int score) {
    final safeScore = score.clamp(0, 100);
    if (safeScore >= 75) {
      return ReadinessAssessment(
        score: safeScore,
        level: ReadinessLevel.optimal,
        headline: 'Listo para apretar',
        recommendation:
            'Tu recuperación está en zona óptima. Aprovecha para buscar '
            'sobrecarga progresiva (+2.5% de carga o +1 repetición) en la rutina de hoy.',
      );
    }
    if (safeScore >= 50) {
      return ReadinessAssessment(
        score: safeScore,
        level: ReadinessLevel.moderate,
        headline: 'Modo mantenimiento',
        recommendation:
            'Recuperación moderada. Mantén tus cargas habituales con técnica limpia '
            'o reduce 1 serie en ejercicios compuestos si notas fatiga.',
      );
    }
    return ReadinessAssessment(
      score: safeScore,
      level: ReadinessLevel.low,
      headline: 'Descarga / Recuperación',
      recommendation:
          'Fatiga acumulada o descanso insuficiente. Prioriza cardio suave en '
          'caminadora (Zona 2) y completa una micro-rutina de movilidad postural.',
    );
  }

  /// Sugiere el ID de micro-rutina postural ideal según molestias o readiness.
  String recommendedMobilityRoutineId({
    List<String> soreMuscles = const <String>[],
    ReadinessLevel level = ReadinessLevel.pending,
  }) {
    final normalized = soreMuscles.map((e) => e.toLowerCase()).toList();
    if (normalized.any((m) => m.contains('lumbar'))) {
      return 'lumbar_decompression';
    }
    if (normalized.any((m) => m.contains('cuello') || m.contains('espalda'))) {
      return 'desk_neck_traps';
    }
    if (normalized.any((m) => m.contains('muñeca') || m.contains('brazo'))) {
      return 'wrists_forearms_care';
    }
    if (normalized.any(
      (m) => m.contains('cuádriceps') || m.contains('femoral'),
    )) {
      return 'hips_flexors_mobility';
    }
    if (level == ReadinessLevel.optimal) {
      return 'general_preworkout_warmup';
    }
    return 'desk_neck_traps';
  }

  double _scoreSleepHours(double hours) {
    final clamped = hours.clamp(0.0, 12.0);
    if (clamped >= 7.5 && clamped <= 9.0) {
      return 35.0;
    }
    if (clamped > 9.0) {
      // Dormir en exceso extremo reduce ligeramente el puntaje óptimo.
      return (35.0 - (clamped - 9.0) * 2.5).clamp(26.0, 35.0);
    }
    if (clamped >= 6.0) {
      // 6.0h -> 21 pts, 7.5h -> 35 pts
      return 21.0 + ((clamped - 6.0) / 1.5) * 14.0;
    }
    if (clamped >= 4.0) {
      // 4.0h -> 4 pts, 6.0h -> 21 pts
      return 4.0 + ((clamped - 4.0) / 2.0) * 17.0;
    }
    return clamped;
  }
}
