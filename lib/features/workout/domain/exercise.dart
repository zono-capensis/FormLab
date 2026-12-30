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

/// Nivel de impacto articular / axial del ejercicio.
enum ImpactLevel {
  low('low', 'Bajo impacto'),
  medium('medium', 'Impacto medio'),
  high('high', 'Alto impacto');

  const ImpactLevel(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ImpactLevel fromDbValue(String? value) {
    return ImpactLevel.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => ImpactLevel.low,
    );
  }
}

/// Entorno principal donde se ejecuta el ejercicio.
enum ExerciseEnvironment {
  gym('gym', 'Gym'),
  park('park', 'Parque'),
  home('home', 'Casa'),
  pool('pool', 'Piscina');

  const ExerciseEnvironment(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ExerciseEnvironment fromDbValue(String? value) {
    return ExerciseEnvironment.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => ExerciseEnvironment.gym,
    );
  }
}

/// Etiquetas de articulaciones sometidas a mayor carga mecánica.
abstract final class JointLoadTags {
  static const String knees = 'knees';
  static const String lowerBack = 'lower_back';
  static const String shoulders = 'shoulders';
  static const String wrists = 'wrists';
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
    this.impactLevel = ImpactLevel.low,
    this.jointLoadTags = const <String>[],
    this.environment = ExerciseEnvironment.gym,
    this.nameEn,
    this.descriptionEn,
    this.isCustom = false,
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
  final ImpactLevel impactLevel;
  final List<String> jointLoadTags;
  final ExerciseEnvironment environment;
  final String? nameEn;
  final String? descriptionEn;
  final bool isCustom;

  Exercise copyWith({
    String? id,
    String? name,
    String? description,
    MuscleGroup? primaryMuscle,
    List<String>? secondaryMuscles,
    MovementPattern? movementPattern,
    EquipmentType? equipment,
    FatigueLevel? fatigueLevel,
    List<String>? jointFriendlyTags,
    List<String>? postureCues,
    String? commonMistake,
    String? mediaAsset,
    String? videoUrl,
    ImpactLevel? impactLevel,
    List<String>? jointLoadTags,
    ExerciseEnvironment? environment,
    String? nameEn,
    String? descriptionEn,
    bool? isCustom,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      primaryMuscle: primaryMuscle ?? this.primaryMuscle,
      secondaryMuscles: secondaryMuscles ?? this.secondaryMuscles,
      movementPattern: movementPattern ?? this.movementPattern,
      equipment: equipment ?? this.equipment,
      fatigueLevel: fatigueLevel ?? this.fatigueLevel,
      jointFriendlyTags: jointFriendlyTags ?? this.jointFriendlyTags,
      postureCues: postureCues ?? this.postureCues,
      commonMistake: commonMistake ?? this.commonMistake,
      mediaAsset: mediaAsset ?? this.mediaAsset,
      videoUrl: videoUrl ?? this.videoUrl,
      impactLevel: impactLevel ?? this.impactLevel,
      jointLoadTags: jointLoadTags ?? this.jointLoadTags,
      environment: environment ?? this.environment,
      nameEn: nameEn ?? this.nameEn,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  /// Devuelve el nombre adaptado al idioma activo (`en` o `es`).
  String localizedName(String languageCode) {
    if (languageCode == 'en' && nameEn != null && nameEn!.trim().isNotEmpty) {
      return nameEn!;
    }
    return name;
  }

  /// Devuelve la descripción adaptada al idioma activo (`en` o `es`).
  String localizedDescription(String languageCode) {
    if (languageCode == 'en' &&
        descriptionEn != null &&
        descriptionEn!.trim().isNotEmpty) {
      return descriptionEn!;
    }
    return description;
  }

  /// Indica si el ejercicio supone alta presión/impacto sobre rodillas.
  bool get hasHighKneeLoad =>
      impactLevel == ImpactLevel.high ||
      (jointLoadTags.contains(JointLoadTags.knees) &&
          !jointFriendlyTags.contains(JointFriendlyTags.kneeFriendly));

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
      DatabaseTables.exerciseImpactLevel: impactLevel.dbValue,
      DatabaseTables.exerciseJointLoadTags: jsonEncode(jointLoadTags),
      DatabaseTables.exerciseEnvironment: environment.dbValue,
      DatabaseTables.exerciseNameEn: nameEn,
      DatabaseTables.exerciseDescriptionEn: descriptionEn,
      DatabaseTables.exerciseIsCustom: isCustom ? 1 : 0,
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
      impactLevel: ImpactLevel.fromDbValue(
        map[DatabaseTables.exerciseImpactLevel] as String?,
      ),
      jointLoadTags: _decodeStringList(
        map[DatabaseTables.exerciseJointLoadTags] as String?,
      ),
      environment: ExerciseEnvironment.fromDbValue(
        map[DatabaseTables.exerciseEnvironment] as String?,
      ),
      nameEn: map[DatabaseTables.exerciseNameEn] as String?,
      descriptionEn: map[DatabaseTables.exerciseDescriptionEn] as String?,
      isCustom:
          ((map[DatabaseTables.exerciseIsCustom] as num?)?.toInt() ?? 0) == 1,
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
