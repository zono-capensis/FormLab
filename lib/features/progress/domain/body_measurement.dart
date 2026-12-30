import '../../../core/database/database_tables.dart';

/// Métricas corporales disponibles para tendencia y registro manual opcional.
enum BodyMeasurementField {
  weightKg,
  bodyFatPercent,
  waistCm,
  chestCm,
  armLeftCm,
  armRightCm,
  thighLeftCm,
  thighRightCm,
  hipCm,
  neckCm,
}

/// Ángulo estándar para fotos privadas de progreso local.
enum ProgressPhotoAngle {
  front('front'),
  side('side'),
  back('back');

  const ProgressPhotoAngle(this.dbValue);

  final String dbValue;

  static ProgressPhotoAngle fromDbValue(String? value) {
    return ProgressPhotoAngle.values.firstWhere(
      (item) => item.dbValue == value,
      orElse: () => ProgressPhotoAngle.front,
    );
  }
}

/// Registro cronológico de medidas corporales 100% offline.
///
/// Todos los valores antropométricos son opcionales; el peso se persiste siempre
/// en `kg` para integridad interna y se formatea reactivamente en `kg` o `lb`.
class BodyMeasurement {
  const BodyMeasurement({
    this.id,
    required this.recordedAt,
    this.weightKg,
    this.bodyFatPercent,
    this.waistCm,
    this.chestCm,
    this.armLeftCm,
    this.armRightCm,
    this.thighLeftCm,
    this.thighRightCm,
    this.hipCm,
    this.neckCm,
    this.notes,
  });

  final int? id;
  final DateTime recordedAt;
  final double? weightKg;
  final double? bodyFatPercent;
  final double? waistCm;
  final double? chestCm;
  final double? armLeftCm;
  final double? armRightCm;
  final double? thighLeftCm;
  final double? thighRightCm;
  final double? hipCm;
  final double? neckCm;
  final String? notes;

  bool get hasAnyMetric =>
      weightKg != null ||
      bodyFatPercent != null ||
      waistCm != null ||
      chestCm != null ||
      armLeftCm != null ||
      armRightCm != null ||
      thighLeftCm != null ||
      thighRightCm != null ||
      hipCm != null ||
      neckCm != null;

  double? valueForField(BodyMeasurementField field) {
    return switch (field) {
      BodyMeasurementField.weightKg => weightKg,
      BodyMeasurementField.bodyFatPercent => bodyFatPercent,
      BodyMeasurementField.waistCm => waistCm,
      BodyMeasurementField.chestCm => chestCm,
      BodyMeasurementField.armLeftCm => armLeftCm,
      BodyMeasurementField.armRightCm => armRightCm,
      BodyMeasurementField.thighLeftCm => thighLeftCm,
      BodyMeasurementField.thighRightCm => thighRightCm,
      BodyMeasurementField.hipCm => hipCm,
      BodyMeasurementField.neckCm => neckCm,
    };
  }

  BodyMeasurement copyWith({
    int? id,
    DateTime? recordedAt,
    double? weightKg,
    double? bodyFatPercent,
    double? waistCm,
    double? chestCm,
    double? armLeftCm,
    double? armRightCm,
    double? thighLeftCm,
    double? thighRightCm,
    double? hipCm,
    double? neckCm,
    String? notes,
  }) {
    return BodyMeasurement(
      id: id ?? this.id,
      recordedAt: recordedAt ?? this.recordedAt,
      weightKg: weightKg ?? this.weightKg,
      bodyFatPercent: bodyFatPercent ?? this.bodyFatPercent,
      waistCm: waistCm ?? this.waistCm,
      chestCm: chestCm ?? this.chestCm,
      armLeftCm: armLeftCm ?? this.armLeftCm,
      armRightCm: armRightCm ?? this.armRightCm,
      thighLeftCm: thighLeftCm ?? this.thighLeftCm,
      thighRightCm: thighRightCm ?? this.thighRightCm,
      hipCm: hipCm ?? this.hipCm,
      neckCm: neckCm ?? this.neckCm,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.bodyMeasurementId: id,
      DatabaseTables.bodyMeasurementRecordedAt: recordedAt.toIso8601String(),
      DatabaseTables.bodyMeasurementWeightKg: weightKg,
      DatabaseTables.bodyMeasurementBodyFatPercent: bodyFatPercent,
      DatabaseTables.bodyMeasurementWaistCm: waistCm,
      DatabaseTables.bodyMeasurementChestCm: chestCm,
      DatabaseTables.bodyMeasurementArmLeftCm: armLeftCm,
      DatabaseTables.bodyMeasurementArmRightCm: armRightCm,
      DatabaseTables.bodyMeasurementThighLeftCm: thighLeftCm,
      DatabaseTables.bodyMeasurementThighRightCm: thighRightCm,
      DatabaseTables.bodyMeasurementHipCm: hipCm,
      DatabaseTables.bodyMeasurementNeckCm: neckCm,
      DatabaseTables.bodyMeasurementNotes: notes,
    };
  }

  factory BodyMeasurement.fromMap(Map<String, Object?> map) {
    return BodyMeasurement(
      id: map[DatabaseTables.bodyMeasurementId] as int?,
      recordedAt: DateTime.parse(
        map[DatabaseTables.bodyMeasurementRecordedAt] as String,
      ),
      weightKg: (map[DatabaseTables.bodyMeasurementWeightKg] as num?)
          ?.toDouble(),
      bodyFatPercent:
          (map[DatabaseTables.bodyMeasurementBodyFatPercent] as num?)
              ?.toDouble(),
      waistCm: (map[DatabaseTables.bodyMeasurementWaistCm] as num?)?.toDouble(),
      chestCm: (map[DatabaseTables.bodyMeasurementChestCm] as num?)?.toDouble(),
      armLeftCm: (map[DatabaseTables.bodyMeasurementArmLeftCm] as num?)
          ?.toDouble(),
      armRightCm: (map[DatabaseTables.bodyMeasurementArmRightCm] as num?)
          ?.toDouble(),
      thighLeftCm: (map[DatabaseTables.bodyMeasurementThighLeftCm] as num?)
          ?.toDouble(),
      thighRightCm: (map[DatabaseTables.bodyMeasurementThighRightCm] as num?)
          ?.toDouble(),
      hipCm: (map[DatabaseTables.bodyMeasurementHipCm] as num?)?.toDouble(),
      neckCm: (map[DatabaseTables.bodyMeasurementNeckCm] as num?)?.toDouble(),
      notes: map[DatabaseTables.bodyMeasurementNotes] as String?,
    );
  }
}

/// Metadatos de una foto privada de progreso almacenada en el directorio interno
/// privado de la aplicación (`getApplicationDocumentsDirectory`).
///
/// Por privacidad, nunca se exporta a JSON, galería pública ni servicios externos.
class ProgressPhoto {
  const ProgressPhoto({
    this.id,
    required this.recordedAt,
    required this.angle,
    required this.localPath,
    this.notes,
  });

  final int? id;
  final DateTime recordedAt;
  final ProgressPhotoAngle angle;
  final String localPath;
  final String? notes;

  ProgressPhoto copyWith({
    int? id,
    DateTime? recordedAt,
    ProgressPhotoAngle? angle,
    String? localPath,
    String? notes,
  }) {
    return ProgressPhoto(
      id: id ?? this.id,
      recordedAt: recordedAt ?? this.recordedAt,
      angle: angle ?? this.angle,
      localPath: localPath ?? this.localPath,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) DatabaseTables.progressPhotoId: id,
      DatabaseTables.progressPhotoRecordedAt: recordedAt.toIso8601String(),
      DatabaseTables.progressPhotoAngle: angle.dbValue,
      DatabaseTables.progressPhotoLocalPath: localPath,
      DatabaseTables.progressPhotoNotes: notes,
    };
  }

  factory ProgressPhoto.fromMap(Map<String, Object?> map) {
    return ProgressPhoto(
      id: map[DatabaseTables.progressPhotoId] as int?,
      recordedAt: DateTime.parse(
        map[DatabaseTables.progressPhotoRecordedAt] as String,
      ),
      angle: ProgressPhotoAngle.fromDbValue(
        map[DatabaseTables.progressPhotoAngle] as String?,
      ),
      localPath: map[DatabaseTables.progressPhotoLocalPath] as String,
      notes: map[DatabaseTables.progressPhotoNotes] as String?,
    );
  }
}
