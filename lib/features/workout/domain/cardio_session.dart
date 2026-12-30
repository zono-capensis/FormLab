import '../../../core/database/database_tables.dart';

/// Modalidades soportadas en el módulo de cardio y caminadora.
enum CardioType {
  treadmill('caminadora', 'Caminadora'),
  walk('caminata', 'Caminata'),
  bike('bicicleta', 'Bicicleta'),
  elliptical('eliptica', 'Elíptica'),
  other('otro', 'Otro');

  const CardioType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static CardioType fromDbValue(String value) {
    return CardioType.values.firstWhere(
      (type) => type.dbValue == value,
      orElse: () => CardioType.other,
    );
  }
}

/// Sesión registrada de cardio o caminadora.
class CardioSession {
  const CardioSession({
    this.id,
    required this.type,
    required this.durationMinutes,
    this.inclinePercent,
    this.speedKmh,
    this.distanceKm,
    this.steps,
    required this.estimatedCalories,
    this.notes,
    required this.createdAt,
  });

  final int? id;
  final CardioType type;
  final int durationMinutes;
  final double? inclinePercent;
  final double? speedKmh;
  final double? distanceKm;
  final int? steps;
  final int estimatedCalories;
  final String? notes;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.cardioId: id,
      DatabaseTables.cardioType: type.dbValue,
      DatabaseTables.cardioDurationMinutes: durationMinutes,
      DatabaseTables.cardioInclinePercent: inclinePercent,
      DatabaseTables.cardioSpeedKmh: speedKmh,
      DatabaseTables.cardioDistanceKm: distanceKm,
      DatabaseTables.cardioSteps: steps,
      DatabaseTables.cardioEstimatedCalories: estimatedCalories,
      DatabaseTables.cardioNotes: notes,
      DatabaseTables.cardioCreatedAt: createdAt.toIso8601String(),
    };
  }

  factory CardioSession.fromMap(Map<String, Object?> map) {
    return CardioSession(
      id: map[DatabaseTables.cardioId] as int?,
      type: CardioType.fromDbValue(map[DatabaseTables.cardioType] as String),
      durationMinutes: map[DatabaseTables.cardioDurationMinutes] as int,
      inclinePercent: (map[DatabaseTables.cardioInclinePercent] as num?)
          ?.toDouble(),
      speedKmh: (map[DatabaseTables.cardioSpeedKmh] as num?)?.toDouble(),
      distanceKm: (map[DatabaseTables.cardioDistanceKm] as num?)?.toDouble(),
      steps: map[DatabaseTables.cardioSteps] as int?,
      estimatedCalories: map[DatabaseTables.cardioEstimatedCalories] as int,
      notes: map[DatabaseTables.cardioNotes] as String?,
      createdAt: DateTime.parse(map[DatabaseTables.cardioCreatedAt] as String),
    );
  }

  CardioSession copyWith({
    int? id,
    CardioType? type,
    int? durationMinutes,
    double? inclinePercent,
    double? speedKmh,
    double? distanceKm,
    int? steps,
    int? estimatedCalories,
    String? notes,
    DateTime? createdAt,
  }) {
    return CardioSession(
      id: id ?? this.id,
      type: type ?? this.type,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      inclinePercent: inclinePercent ?? this.inclinePercent,
      speedKmh: speedKmh ?? this.speedKmh,
      distanceKm: distanceKm ?? this.distanceKm,
      steps: steps ?? this.steps,
      estimatedCalories: estimatedCalories ?? this.estimatedCalories,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Estimador de gasto calórico basado en ecuaciones MET / ACSM.
abstract final class CardioCalorieEstimator {
  static int estimate({
    required CardioType type,
    required int durationMinutes,
    double? speedKmh,
    double? inclinePercent,
    double bodyWeightKg = 75.0,
  }) {
    if (durationMinutes <= 0) {
      return 0;
    }

    final met = _computeMet(
      type: type,
      speedKmh: speedKmh,
      inclinePercent: inclinePercent,
    );

    final kcal = met * 3.5 * bodyWeightKg / 200.0 * durationMinutes;
    return kcal.round().clamp(1, 5000);
  }

  static double _computeMet({
    required CardioType type,
    double? speedKmh,
    double? inclinePercent,
  }) {
    final incline = (inclinePercent ?? 0).clamp(0.0, 25.0);
    final grade = incline / 100.0;

    switch (type) {
      case CardioType.treadmill:
      case CardioType.walk:
        final speed = (speedKmh ?? (type == CardioType.treadmill ? 5.2 : 4.8))
            .clamp(1.5, 22.0);
        final speedMetersPerMin = speed * 1000.0 / 60.0;
        // Ecuaciones metabólicas ACSM para caminata (< 8 km/h) o trote/carrera.
        final double vo2;
        if (speed < 8.0) {
          vo2 =
              3.5 +
              (0.1 * speedMetersPerMin) +
              (1.8 * speedMetersPerMin * grade);
        } else {
          vo2 =
              3.5 +
              (0.2 * speedMetersPerMin) +
              (0.9 * speedMetersPerMin * grade);
        }
        return (vo2 / 3.5).clamp(2.5, 18.0);
      case CardioType.bike:
        final speed = (speedKmh ?? 18.0).clamp(5.0, 45.0);
        return (3.5 + (speed - 10.0) * 0.35 + incline * 0.25).clamp(3.5, 14.0);
      case CardioType.elliptical:
        return (5.5 + incline * 0.2).clamp(4.5, 11.0);
      case CardioType.other:
        return 5.0;
    }
  }
}
