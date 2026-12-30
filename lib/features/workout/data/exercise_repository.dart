import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/exercise.dart';
import 'exercise_seed.dart';

/// Repositorio offline-first para consultar y filtrar el catálogo de ejercicios.
class ExerciseRepository {
  ExerciseRepository({AppDatabase? database, List<Exercise>? fallbackExercises})
    : _database = database ?? AppDatabase.instance,
      _fallbackExercises = fallbackExercises != null
          ? List<Exercise>.from(fallbackExercises)
          : null;

  final AppDatabase _database;
  final List<Exercise>? _fallbackExercises;

  /// Carga los ejercicios desde SQLite aplicando filtros de músculo, equipo, entorno, impacto y búsqueda.
  Future<List<Exercise>> getExercises({
    String query = '',
    MuscleGroup? primaryMuscle,
    EquipmentType? equipment,
    ExerciseEnvironment? environment,
    bool lowImpactOnly = false,
  }) async {
    List<Exercise> items;
    if (_fallbackExercises != null) {
      items = _fallbackExercises
          .where((exercise) {
            if (primaryMuscle != null &&
                exercise.primaryMuscle != primaryMuscle) {
              return false;
            }
            if (equipment != null && exercise.equipment != equipment) {
              return false;
            }
            if (environment != null && exercise.environment != environment) {
              return false;
            }
            return true;
          })
          .toList(growable: false);
    } else {
      try {
        items = await _database.getExercises(
          primaryMuscle: primaryMuscle,
          equipment: equipment,
          environment: environment,
        );
      } catch (e, st) {
        logAppError('ExerciseRepository.getExercises', e, st);
        items = initialExerciseSeed
            .where((exercise) {
              if (primaryMuscle != null &&
                  exercise.primaryMuscle != primaryMuscle) {
                return false;
              }
              if (equipment != null && exercise.equipment != equipment) {
                return false;
              }
              if (environment != null && exercise.environment != environment) {
                return false;
              }
              return true;
            })
            .toList(growable: false);
      }
    }

    if (lowImpactOnly) {
      items = items
          .where((e) => e.impactLevel == ImpactLevel.low && !e.hasHighKneeLoad)
          .toList(growable: false);
    }

    final normalizedQuery = _normalizeText(query.trim());
    if (normalizedQuery.isEmpty) {
      return items;
    }

    return items
        .where((exercise) {
          final normalizedName = _normalizeText(exercise.name);
          final normalizedNameEn = _normalizeText(exercise.nameEn ?? '');
          final normalizedMuscle = _normalizeText(exercise.primaryMuscle.label);
          final normalizedEquipment = _normalizeText(exercise.equipment.label);
          final normalizedEnvironment = _normalizeText(
            exercise.environment.label,
          );
          return normalizedName.contains(normalizedQuery) ||
              normalizedNameEn.contains(normalizedQuery) ||
              normalizedMuscle.contains(normalizedQuery) ||
              normalizedEquipment.contains(normalizedQuery) ||
              normalizedEnvironment.contains(normalizedQuery);
        })
        .toList(growable: false);
  }

  /// Devuelve el total de ejercicios disponibles en la base local.
  Future<int> countExercises() async {
    if (_fallbackExercises != null) {
      return _fallbackExercises.length;
    }
    try {
      return await _database.countExercises();
    } catch (e, st) {
      logAppError('ExerciseRepository.countExercises', e, st);
      return initialExerciseSeed.length;
    }
  }

  /// Guarda o actualiza un ejercicio personalizado (`isCustom = true`).
  Future<void> saveCustomExercise(Exercise exercise) async {
    final custom = exercise.copyWith(isCustom: true);
    if (_fallbackExercises != null) {
      final idx = _fallbackExercises.indexWhere((e) => e.id == custom.id);
      if (idx >= 0) {
        _fallbackExercises[idx] = custom;
      } else {
        _fallbackExercises.add(custom);
      }
      return;
    }
    await _database.upsertExercise(custom);
  }

  /// Elimina un ejercicio personalizado (`isCustom = true`). Devuelve `false` si está referenciado.
  Future<bool> deleteCustomExercise(String id) async {
    if (_fallbackExercises != null) {
      final before = _fallbackExercises.length;
      _fallbackExercises.removeWhere((e) => e.id == id && e.isCustom);
      return _fallbackExercises.length < before;
    }
    return _database.deleteCustomExercise(id);
  }

  Future<List<Exercise>> getCustomExercises() async {
    if (_fallbackExercises != null) {
      return _fallbackExercises
          .where((e) => e.isCustom)
          .toList(growable: false);
    }
    try {
      return await _database.getCustomExercises();
    } catch (e, st) {
      logAppError('ExerciseRepository.getCustomExercises', e, st);
      return const <Exercise>[];
    }
  }

  /// Normaliza minúsculas y tildes para búsquedas rápidas en español.
  static String _normalizeText(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }
}
