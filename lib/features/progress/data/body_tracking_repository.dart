import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/body_measurement.dart';

typedef PrivateDirectoryProvider = Future<Directory> Function();

/// Repositorio offline-first para medidas corporales y fotos privadas de progreso.
///
/// Privacidad: las fotos se copian exclusivamente al subdirectorio interno
/// `private_progress_photos` dentro de `getApplicationDocumentsDirectory` con
/// marcador `.nomedia` para impedir indexación en la galería pública.
class BodyTrackingRepository {
  BodyTrackingRepository({
    AppDatabase? database,
    PrivateDirectoryProvider? documentsDirectoryProvider,
    List<BodyMeasurement>? inMemoryMeasurements,
    List<ProgressPhoto>? inMemoryPhotos,
  }) : _database = database ?? AppDatabase.instance,
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _inMemoryMeasurements = inMemoryMeasurements != null
           ? List<BodyMeasurement>.from(inMemoryMeasurements)
           : null,
       _inMemoryPhotos = inMemoryPhotos != null
           ? List<ProgressPhoto>.from(inMemoryPhotos)
           : null;

  static const String privatePhotosFolderName = 'private_progress_photos';

  final AppDatabase _database;
  final PrivateDirectoryProvider _documentsDirectoryProvider;
  final List<BodyMeasurement>? _inMemoryMeasurements;
  final List<ProgressPhoto>? _inMemoryPhotos;
  int _nextMemoryId = 1000;

  // ---------------------------------------------------------------------------
  // Medidas corporales
  // ---------------------------------------------------------------------------

  Future<List<BodyMeasurement>> getMeasurements({int limit = 500}) async {
    if (_inMemoryMeasurements != null) {
      final sorted = List<BodyMeasurement>.from(_inMemoryMeasurements)
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      return sorted.take(limit).toList(growable: false);
    }
    try {
      return await _database.getBodyMeasurements(limit: limit);
    } catch (e, st) {
      logAppError('BodyTrackingRepository.getMeasurements', e, st);
      return const <BodyMeasurement>[];
    }
  }

  Future<BodyMeasurement> saveMeasurement(BodyMeasurement measurement) async {
    if (_inMemoryMeasurements != null) {
      final saved = measurement.copyWith(id: measurement.id ?? _nextMemoryId++);
      _inMemoryMeasurements.add(saved);
      return saved;
    }
    final id = await _database.saveBodyMeasurement(measurement);
    return measurement.copyWith(id: id);
  }

  Future<void> deleteMeasurement(int id) async {
    if (_inMemoryMeasurements != null) {
      _inMemoryMeasurements.removeWhere((m) => m.id == id);
      return;
    }
    await _database.deleteBodyMeasurement(id);
  }

  // ---------------------------------------------------------------------------
  // Fotos privadas de progreso
  // ---------------------------------------------------------------------------

  Future<List<ProgressPhoto>> getPhotos({
    ProgressPhotoAngle? angle,
    int limit = 500,
  }) async {
    if (_inMemoryPhotos != null) {
      final filtered =
          _inMemoryPhotos
              .where((photo) => angle == null || photo.angle == angle)
              .toList()
            ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      return filtered.take(limit).toList(growable: false);
    }
    try {
      return await _database.getProgressPhotos(angle: angle, limit: limit);
    } catch (e, st) {
      logAppError('BodyTrackingRepository.getPhotos', e, st);
      return const <ProgressPhoto>[];
    }
  }

  /// Copia [sourceImagePath] al directorio privado de la aplicación y guarda el
  /// registro en SQLite. Nunca guarda en la galería pública ni envía a red.
  Future<ProgressPhoto> importPrivatePhoto({
    required String sourceImagePath,
    required ProgressPhotoAngle angle,
    DateTime? recordedAt,
    String? notes,
  }) async {
    final timestamp = recordedAt ?? DateTime.now();
    final privatePath = await _copyToPrivateStorage(
      sourceImagePath: sourceImagePath,
      angle: angle,
      timestamp: timestamp,
    );
    final photo = ProgressPhoto(
      recordedAt: timestamp,
      angle: angle,
      localPath: privatePath,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );

    if (_inMemoryPhotos != null) {
      final saved = photo.copyWith(id: _nextMemoryId++);
      _inMemoryPhotos.add(saved);
      return saved;
    }
    final id = await _database.saveProgressPhoto(photo);
    return photo.copyWith(id: id);
  }

  /// Elimina tanto el registro en SQLite como el archivo físico privado.
  Future<void> deletePhoto(ProgressPhoto photo) async {
    if (_inMemoryPhotos != null) {
      _inMemoryPhotos.removeWhere(
        (item) =>
            (photo.id != null && item.id == photo.id) ||
            item.localPath == photo.localPath,
      );
    } else if (photo.id != null) {
      await _database.deleteProgressPhoto(photo.id!);
    }

    await _deletePhysicalFileIfExists(photo.localPath);
  }

  Future<String> _copyToPrivateStorage({
    required String sourceImagePath,
    required ProgressPhotoAngle angle,
    required DateTime timestamp,
  }) async {
    final baseDir = await _documentsDirectoryProvider();
    final photosDir = Directory(p.join(baseDir.path, privatePhotosFolderName));
    if (!photosDir.existsSync()) {
      photosDir.createSync(recursive: true);
    }

    // Evita que escáneres multimedia de Android indexen fotos privadas en galería.
    final noMediaFile = File(p.join(photosDir.path, '.nomedia'));
    if (!noMediaFile.existsSync()) {
      noMediaFile.writeAsStringSync('');
    }

    final ext = p.extension(sourceImagePath).toLowerCase();
    final safeExt = ext.isNotEmpty && ext.length <= 5 ? ext : '.jpg';
    final fileName =
        'progress_${angle.dbValue}_${timestamp.millisecondsSinceEpoch}$safeExt';
    final targetPath = p.join(photosDir.path, fileName);

    final sourceFile = File(sourceImagePath);
    if (!sourceFile.existsSync()) {
      throw FileSystemException(
        'Source image file does not exist',
        sourceImagePath,
      );
    }
    await sourceFile.copy(targetPath);
    return targetPath;
  }

  Future<void> _deletePhysicalFileIfExists(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (e, st) {
      logAppError('BodyTrackingRepository._deletePhysicalFileIfExists', e, st);
    }
  }
}
