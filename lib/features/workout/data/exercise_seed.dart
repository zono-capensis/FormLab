import '../domain/exercise.dart';
import 'exercise_seed_core.dart';
import 'exercise_seed_extended.dart';

/// Catálogo semilla completo de FormLab (Exercise Library 2.0 · 100 ejercicios).
///
/// Equilibrado entre entornos (`gym`, `home`, `park`, `pool`), equipamiento
/// (barra, mancuernas, poleas, máquinas, peso corporal, bandas y kettlebells)
/// y patrones biomecánicos, manteniendo intactos los 36 IDs originales.
const List<Exercise> initialExerciseSeed = <Exercise>[
  ...coreExerciseSeed,
  ...extendedExerciseSeed,
];
