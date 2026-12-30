import '../../../core/database/database_tables.dart';

/// Periodización por mesociclo con fases de acumulación y semana de descarga opcional.
class Mesocycle {
  const Mesocycle({
    this.id,
    required this.name,
    required this.totalWeeks,
    required this.currentWeek,
    required this.includeDeloadWeek,
    required this.startDate,
    required this.isActive,
    this.notes,
  });

  static const List<int> standardWeekLengths = <int>[4, 5, 6];

  final int? id;
  final String name;
  final int totalWeeks;
  final int currentWeek;
  final bool includeDeloadWeek;
  final DateTime startDate;
  final bool isActive;
  final String? notes;

  /// Verdadero cuando el mesociclo está activo y en su última semana de descarga.
  bool get isDeloadWeek =>
      isActive && includeDeloadWeek && currentWeek >= totalWeeks;

  double get progressFraction =>
      totalWeeks > 0 ? (currentWeek / totalWeeks).clamp(0.0, 1.0) : 0.0;

  bool get canAdvanceWeek => currentWeek < totalWeeks;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.mesocycleId: id,
      DatabaseTables.mesocycleName: name,
      DatabaseTables.mesocycleTotalWeeks: totalWeeks,
      DatabaseTables.mesocycleCurrentWeek: currentWeek,
      DatabaseTables.mesocycleIncludeDeloadWeek: includeDeloadWeek ? 1 : 0,
      DatabaseTables.mesocycleStartDate: startDate.toIso8601String(),
      DatabaseTables.mesocycleIsActive: isActive ? 1 : 0,
      DatabaseTables.mesocycleNotes: notes,
    };
  }

  factory Mesocycle.fromMap(Map<String, Object?> map) {
    return Mesocycle(
      id: map[DatabaseTables.mesocycleId] as int?,
      name: map[DatabaseTables.mesocycleName] as String,
      totalWeeks: map[DatabaseTables.mesocycleTotalWeeks] as int,
      currentWeek: map[DatabaseTables.mesocycleCurrentWeek] as int,
      includeDeloadWeek:
          (map[DatabaseTables.mesocycleIncludeDeloadWeek] as int) == 1,
      startDate: DateTime.parse(
        map[DatabaseTables.mesocycleStartDate] as String,
      ),
      isActive: (map[DatabaseTables.mesocycleIsActive] as int) == 1,
      notes: map[DatabaseTables.mesocycleNotes] as String?,
    );
  }

  Mesocycle copyWith({
    int? id,
    String? name,
    int? totalWeeks,
    int? currentWeek,
    bool? includeDeloadWeek,
    DateTime? startDate,
    bool? isActive,
    String? notes,
  }) {
    return Mesocycle(
      id: id ?? this.id,
      name: name ?? this.name,
      totalWeeks: totalWeeks ?? this.totalWeeks,
      currentWeek: currentWeek ?? this.currentWeek,
      includeDeloadWeek: includeDeloadWeek ?? this.includeDeloadWeek,
      startDate: startDate ?? this.startDate,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
    );
  }
}
