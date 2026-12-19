import 'dart:convert';

import '../../../core/database/database_tables.dart';

/// Grupos musculares principales usados para catálogo, filtros y generador.
enum MuscleGroup {
  chest('chest', 'Pecho'),
  back('back', 'Espalda'),
  shoulders('shoulders', 'Hombro'),
  quads('quads', 'Cuádriceps'),
  hamstringsGlutes('hamstrings_glutes', 'Femoral / Glúteo'),
  biceps('biceps', 'Bíceps'),
  triceps('triceps', 'Tríceps'),
  core('core', 'Core');

  const MuscleGroup(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MuscleGroup fromDbValue(String value) {
    return MuscleGroup.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => MuscleGroup.core,
    );
  }
}

/// Patrones biomecánicos clave para rutinas balanceadas y reemplazos en vivo.
enum MovementPattern {
  horizontalPush('horizontal_push', 'Empuje horizontal'),
  verticalPush('vertical_push', 'Empuje vertical'),
  horizontalPull('horizontal_pull', 'Jalón horizontal'),
  verticalPull('vertical_pull', 'Jalón vertical'),
  kneeDominant('knee_dominant', 'Dominante de rodilla'),
  hipHinge('hip_hinge', 'Bisagra de cadera'),
  core('core', 'Core'),
  isolation('isolation', 'Aislamiento');

  const MovementPattern(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MovementPattern fromDbValue(String value) {
    return MovementPattern.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => MovementPattern.isolation,
    );
  }
}

/// Equipamiento requerido para filtrar y adaptar el entrenamiento al entorno.
enum EquipmentType {
  barbell('barbell', 'Barra'),
  dumbbells('dumbbells', 'Mancuernas'),
  cable('cable', 'Polea'),
  machine('machine', 'Máquina'),
  bodyweight('bodyweight', 'Peso corporal'),
  band('band', 'Banda');

  const EquipmentType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static EquipmentType fromDbValue(String value) {
    return EquipmentType.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => EquipmentType.bodyweight,
    );
  }
}

/// Coste de fatiga sistémica/neuromuscular del ejercicio.
enum FatigueLevel {
  low('low', 'Bajo'),
  medium('medium', 'Medio'),
  high('high', 'Alto');

  const FatigueLevel(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static FatigueLevel fromDbValue(String value) {
    return FatigueLevel.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => FatigueLevel.medium,
    );
  }
}

/// Etiquetas estándar de cuidado articular para reemplazos adaptativos.
abstract final class JointFriendlyTags {
  static const String lowBackSafe = 'low_back_safe';
  static const String wristFriendly = 'wrist_friendly';
  static const String kneeFriendly = 'knee_friendly';
  static const String shoulderFriendly = 'shoulder_friendly';
  static const String elbowFriendly = 'elbow_friendly';

  static String labelFor(String tag) {
    return switch (tag) {
      lowBackSafe => 'Cuida zona lumbar',
      wristFriendly => 'Amigable con muñecas',
      kneeFriendly => 'Amigable con rodillas',
      shoulderFriendly => 'Cuida hombros',
      elbowFriendly => 'Amigable con codos',
      _ => tag.replaceAll('_', ' '),
    };
  }
}

/// Entidad principal del catálogo de ejercicios con metadatos técnicos y de IA.
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.description,
    required this.primaryMuscle,
    required this.secondaryMuscles,
    required this.movementPattern,
    required this.equipment,
    required this.fatigueLevel,
    required this.jointFriendlyTags,
    required this.postureCues,
    required this.commonMistake,
    this.mediaAsset,
    this.videoUrl,
  });

  final String id;
  final String name;
  final String description;
  final MuscleGroup primaryMuscle;
  final List<String> secondaryMuscles;
  final MovementPattern movementPattern;
  final EquipmentType equipment;
  final FatigueLevel fatigueLevel;
  final List<String> jointFriendlyTags;
  final List<String> postureCues;
  final String commonMistake;
  final String? mediaAsset;
  final String? videoUrl;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      DatabaseTables.exerciseId: id,
      DatabaseTables.exerciseName: name,
      DatabaseTables.exerciseDescription: description,
      DatabaseTables.exercisePrimaryMuscle: primaryMuscle.dbValue,
      DatabaseTables.exerciseSecondaryMuscles: jsonEncode(secondaryMuscles),
      DatabaseTables.exerciseMovementPattern: movementPattern.dbValue,
      DatabaseTables.exerciseEquipment: equipment.dbValue,
      DatabaseTables.exerciseFatigueLevel: fatigueLevel.dbValue,
      DatabaseTables.exerciseJointFriendlyTags: jsonEncode(jointFriendlyTags),
      DatabaseTables.exercisePostureCues: jsonEncode(postureCues),
      DatabaseTables.exerciseCommonMistake: commonMistake,
      DatabaseTables.exerciseMediaAsset: mediaAsset,
      DatabaseTables.exerciseVideoUrl: videoUrl,
    };
  }

  factory Exercise.fromMap(Map<String, Object?> map) {
    return Exercise(
      id: map[DatabaseTables.exerciseId] as String,
      name: map[DatabaseTables.exerciseName] as String,
      description: map[DatabaseTables.exerciseDescription] as String,
      primaryMuscle: MuscleGroup.fromDbValue(
        map[DatabaseTables.exercisePrimaryMuscle] as String,
      ),
      secondaryMuscles: _decodeStringList(
        map[DatabaseTables.exerciseSecondaryMuscles] as String?,
      ),
      movementPattern: MovementPattern.fromDbValue(
        map[DatabaseTables.exerciseMovementPattern] as String,
      ),
      equipment: EquipmentType.fromDbValue(
        map[DatabaseTables.exerciseEquipment] as String,
      ),
      fatigueLevel: FatigueLevel.fromDbValue(
        map[DatabaseTables.exerciseFatigueLevel] as String,
      ),
      jointFriendlyTags: _decodeStringList(
        map[DatabaseTables.exerciseJointFriendlyTags] as String?,
      ),
      postureCues: _decodeStringList(
        map[DatabaseTables.exercisePostureCues] as String?,
      ),
      commonMistake: map[DatabaseTables.exerciseCommonMistake] as String,
      mediaAsset: map[DatabaseTables.exerciseMediaAsset] as String?,
      videoUrl: map[DatabaseTables.exerciseVideoUrl] as String?,
    );
  }

  static List<String> _decodeStringList(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) {
      return const <String>[];
    }
    final decoded = jsonDecode(rawJson);
    if (decoded is List<dynamic>) {
      return decoded.map((item) => item.toString()).toList(growable: false);
    }
    return const <String>[];
  }
}
