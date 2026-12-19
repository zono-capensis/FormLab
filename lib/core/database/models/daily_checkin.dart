import 'dart:convert';

import '../database_tables.dart';

/// Estado del semáforo de recuperación/readiness diario.
enum ReadinessLevel {
  pending('pending', 'Sin registrar'),
  optimal('green', 'Listo para apretar'),
  moderate('yellow', 'Modo mantenimiento'),
  low('red', 'Descarga / Recuperación');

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

/// Modelo local para el registro de Check-in matutino y readiness en SQLite.
class DailyCheckin {
  const DailyCheckin({
    this.id,
    required this.checkinDate,
    this.sleepHours,
    this.sleepQuality,
    this.energyLevel,
    this.stressLevel,
    this.sorenessLevel,
    this.soreMuscles = const <String>[],
    this.readinessScore,
    this.readinessStatus = ReadinessLevel.pending,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;

  /// Fecha en formato ISO corto `YYYY-MM-DD`.
  final String checkinDate;
  final double? sleepHours;

  /// Calidad percibida del sueño (1-5).
  final int? sleepQuality;

  /// Nivel de energía matutina (1-5).
  final int? energyLevel;

  /// Nivel de estrés percibido (1-5, siendo 5 muy alto).
  final int? stressLevel;

  /// Campo heredado de Fase 1 (escala 1-5 de fatiga/dolor general).
  final int? sorenessLevel;

  /// Lista opcional de grupos musculares adoloridos.
  final List<String> soreMuscles;

  /// Puntaje calculado automáticamente (0-100).
  final int? readinessScore;
  final ReadinessLevel readinessStatus;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String formatIsoDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.checkinId: id,
      DatabaseTables.checkinDate: checkinDate,
      DatabaseTables.checkinSleepHours: sleepHours,
      DatabaseTables.checkinSleepQuality: sleepQuality,
      DatabaseTables.checkinEnergyLevel: energyLevel,
      DatabaseTables.checkinStressLevel: stressLevel,
      DatabaseTables.checkinSorenessLevel: sorenessLevel,
      DatabaseTables.checkinSoreMuscles: jsonEncode(soreMuscles),
      DatabaseTables.checkinReadinessScore: readinessScore,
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
      sleepQuality: map[DatabaseTables.checkinSleepQuality] as int?,
      energyLevel: map[DatabaseTables.checkinEnergyLevel] as int?,
      stressLevel: map[DatabaseTables.checkinStressLevel] as int?,
      sorenessLevel: map[DatabaseTables.checkinSorenessLevel] as int?,
      soreMuscles: _decodeStringList(
        map[DatabaseTables.checkinSoreMuscles] as String?,
      ),
      readinessScore: map[DatabaseTables.checkinReadinessScore] as int?,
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
    int? sleepQuality,
    int? energyLevel,
    int? stressLevel,
    int? sorenessLevel,
    List<String>? soreMuscles,
    int? readinessScore,
    ReadinessLevel? readinessStatus,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyCheckin(
      id: id ?? this.id,
      checkinDate: checkinDate ?? this.checkinDate,
      sleepHours: sleepHours ?? this.sleepHours,
      sleepQuality: sleepQuality ?? this.sleepQuality,
      energyLevel: energyLevel ?? this.energyLevel,
      stressLevel: stressLevel ?? this.stressLevel,
      sorenessLevel: sorenessLevel ?? this.sorenessLevel,
      soreMuscles: soreMuscles ?? this.soreMuscles,
      readinessScore: readinessScore ?? this.readinessScore,
      readinessStatus: readinessStatus ?? this.readinessStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static List<String> _decodeStringList(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) {
      return const <String>[];
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List<dynamic>) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {
      return const <String>[];
    }
    return const <String>[];
  }
}
