import '../database_tables.dart';

/// Estado del semáforo de recuperación/readiness diario.
enum ReadinessLevel {
  pending('pending', 'Sin registrar'),
  optimal('green', 'Óptimo'),
  moderate('yellow', 'Moderado'),
  low('red', 'Recuperación');

  const ReadinessLevel(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ReadinessLevel fromDbValue(String? value) {
    return ReadinessLevel.values.firstWhere(
      (level) => level.dbValue == value,
      orElse: () => ReadinessLevel.pending,
    );
  }
}

/// Modelo local para el registro de Check-in matutino en SQLite.
class DailyCheckin {
  const DailyCheckin({
    this.id,
    required this.checkinDate,
    this.sleepHours,
    this.energyLevel,
    this.sorenessLevel,
    this.readinessStatus = ReadinessLevel.pending,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;

  /// Fecha en formato ISO corto `YYYY-MM-DD`.
  final String checkinDate;
  final double? sleepHours;

  /// Escala subjetiva 1-5.
  final int? energyLevel;

  /// Fatiga/dolor muscular en escala 1-5.
  final int? sorenessLevel;
  final ReadinessLevel readinessStatus;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.checkinId: id,
      DatabaseTables.checkinDate: checkinDate,
      DatabaseTables.checkinSleepHours: sleepHours,
      DatabaseTables.checkinEnergyLevel: energyLevel,
      DatabaseTables.checkinSorenessLevel: sorenessLevel,
      DatabaseTables.checkinReadinessStatus: readinessStatus.dbValue,
      DatabaseTables.checkinNotes: notes,
      DatabaseTables.checkinCreatedAt: createdAt.toIso8601String(),
      DatabaseTables.checkinUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  factory DailyCheckin.fromMap(Map<String, Object?> map) {
    return DailyCheckin(
      id: map[DatabaseTables.checkinId] as int?,
      checkinDate: map[DatabaseTables.checkinDate] as String,
      sleepHours: (map[DatabaseTables.checkinSleepHours] as num?)?.toDouble(),
      energyLevel: map[DatabaseTables.checkinEnergyLevel] as int?,
      sorenessLevel: map[DatabaseTables.checkinSorenessLevel] as int?,
      readinessStatus: ReadinessLevel.fromDbValue(
        map[DatabaseTables.checkinReadinessStatus] as String?,
      ),
      notes: map[DatabaseTables.checkinNotes] as String?,
      createdAt: DateTime.parse(map[DatabaseTables.checkinCreatedAt] as String),
      updatedAt: DateTime.parse(map[DatabaseTables.checkinUpdatedAt] as String),
    );
  }

  DailyCheckin copyWith({
    int? id,
    String? checkinDate,
    double? sleepHours,
    int? energyLevel,
    int? sorenessLevel,
    ReadinessLevel? readinessStatus,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyCheckin(
      id: id ?? this.id,
      checkinDate: checkinDate ?? this.checkinDate,
      sleepHours: sleepHours ?? this.sleepHours,
      energyLevel: energyLevel ?? this.energyLevel,
      sorenessLevel: sorenessLevel ?? this.sorenessLevel,
      readinessStatus: readinessStatus ?? this.readinessStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
