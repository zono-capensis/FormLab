import '../../../core/profile/body_composition_classifier.dart';
import '../../../core/profile/user_body_profile.dart';
import 'exercise.dart';
import 'exercise_equivalence_service.dart';

/// Motivos soportados para buscar reemplazos dinámicos 100% offline.
enum SwapReason {
  equipmentUnavailable(
    label: 'Sin equipo',
    description: 'Equipo ocupado o no disponible',
  ),
  lowerFatigue(
    label: 'Menor fatiga',
    description: 'Fatiga acumulada o baja energía hoy',
  ),
  lowBackSafe(
    label: 'Cuidar espalda',
    description: 'Alternativas amigables con zona lumbar',
    jointTag: JointFriendlyTags.lowBackSafe,
  ),
  wristFriendly(
    label: 'Cuidar muñecas',
    description: 'Menor estrés articular en muñecas',
    jointTag: JointFriendlyTags.wristFriendly,
  ),
  kneeFriendly(
    label: 'Cuidar rodillas',
    description: 'Menor carga o impacto sobre rodillas',
    jointTag: JointFriendlyTags.kneeFriendly,
  );

  const SwapReason({
    required this.label,
    required this.description,
    this.jointTag,
  });

  final String label;
  final String description;
  final String? jointTag;
}

/// Alternativa recomendada por el motor offline de reemplazo.
class SwapSuggestion {
  const SwapSuggestion({
    required this.exercise,
    required this.reasonSummary,
    required this.matchScore,
  });

  final Exercise exercise;
  final String reasonSummary;
  final int matchScore;
}

/// Ejercicio complementario sugerido para equilibrar una sesión o día de rutina.
class ComplementarySuggestion {
  const ComplementarySuggestion({
    required this.exercise,
    required this.rationale,
  });

  final Exercise exercise;
  final String rationale;
}

/// Motor puro en Dart (100% offline) para reemplazos en vivo y complementarios.
class ExerciseAdaptationService {
  const ExerciseAdaptationService({
    this.equivalenceService = const ExerciseEquivalenceService(),
  });

  final ExerciseEquivalenceService equivalenceService;

  /// Busca alternativas compatibles para [current] en [catalog] según [reason],
  /// delegando el ranking biomecánico y filtros en [ExerciseEquivalenceService].
  List<SwapSuggestion> findSwapAlternatives({
    required Exercise current,
    required List<Exercise> catalog,
    required SwapReason reason,
    Set<String> excludeExerciseIds = const <String>{},
    ExerciseEnvironment? preferredEnvironment,
    bool strictEnvironment = false,
    Set<EquipmentType>? availableEquipment,
    bool jointSafeMode = false,
    ExerciseRecommendationStrategy? recommendationStrategy,
    UserBodyProfile? bodyProfile,
    String languageCode = 'es',
    int limit = 6,
  }) {
    return equivalenceService
        .findEquivalents(
          current: current,
          catalog: catalog,
          reason: reason,
          excludeExerciseIds: excludeExerciseIds,
          preferredEnvironment: preferredEnvironment,
          strictEnvironment: strictEnvironment,
          availableEquipment: availableEquipment,
          jointSafeMode: jointSafeMode,
          recommendationStrategy: recommendationStrategy,
          bodyProfile: bodyProfile,
          languageCode: languageCode,
          limit: limit,
        )
        .map((eq) => eq.toSwapSuggestion())
        .toList(growable: false);
  }

  /// Indica si conviene advertir al usuario en modo de protección articular.
  bool shouldWarnJointImpact(
    Exercise exercise, {
    required bool jointSafeMode,
    ExerciseRecommendationStrategy? recommendationStrategy,
  }) {
    final effectiveJointSafe =
        jointSafeMode ||
        recommendationStrategy ==
            ExerciseRecommendationStrategy.lowImpactJointSafe;
    return effectiveJointSafe &&
        (exercise.hasHighKneeLoad || exercise.impactLevel == ImpactLevel.high);
  }

  /// Analiza los ejercicios trabajados y sugiere 1 o 2 complementarios ausentes
  /// para equilibrar postura, estabilidad central o cadena posterior.
  List<ComplementarySuggestion> suggestComplementaryExercises({
    required List<Exercise> workedExercises,
    required List<Exercise> catalog,
    int maxSuggestions = 2,
  }) {
    if (workedExercises.isEmpty || catalog.isEmpty) {
      return const <ComplementarySuggestion>[];
    }

    final workedIds = workedExercises.map((e) => e.id).toSet();
    final workedMuscles = workedExercises.map((e) => e.primaryMuscle).toSet();
    final workedPatterns = workedExercises
        .map((e) => e.movementPattern)
        .toSet();

    final suggestions = <ComplementarySuggestion>[];
    final pickedIds = <String>{...workedIds};

    void tryAddCandidate({
      required List<String> preferredIds,
      required bool Function(Exercise e) predicate,
      required String rationale,
    }) {
      if (suggestions.length >= maxSuggestions) {
        return;
      }
      Exercise? match;
      for (final id in preferredIds) {
        for (final item in catalog) {
          if (item.id == id && !pickedIds.contains(item.id)) {
            match = item;
            break;
          }
        }
        if (match != null) {
          break;
        }
      }
      match ??= _firstWhereOrNull(
        catalog,
        (e) => !pickedIds.contains(e.id) && predicate(e),
      );
      if (match != null) {
        pickedIds.add(match.id);
        suggestions.add(
          ComplementarySuggestion(exercise: match, rationale: rationale),
        );
      }
    }

    final hasPush =
        workedPatterns.contains(MovementPattern.horizontalPush) ||
        workedPatterns.contains(MovementPattern.verticalPush) ||
        workedMuscles.contains(MuscleGroup.chest);
    final hasRearDeltBalance =
        workedIds.contains('cable_face_pull') ||
        workedIds.contains('band_pull_apart');
    final hasCore =
        workedPatterns.contains(MovementPattern.core) ||
        workedMuscles.contains(MuscleGroup.core);
    final hasQuads =
        workedMuscles.contains(MuscleGroup.quads) ||
        workedPatterns.contains(MovementPattern.kneeDominant);
    final hasPosteriorChain =
        workedMuscles.contains(MuscleGroup.hamstringsGlutes) ||
        workedPatterns.contains(MovementPattern.hipHinge);
    final hasPull =
        workedPatterns.contains(MovementPattern.horizontalPull) ||
        workedPatterns.contains(MovementPattern.verticalPull) ||
        workedMuscles.contains(MuscleGroup.back);

    // 1. Empuje sin balance escapular / deltoide posterior.
    if (hasPush && !hasRearDeltBalance) {
      tryAddCandidate(
        preferredIds: const <String>['cable_face_pull', 'band_pull_apart'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.shoulders &&
            e.movementPattern == MovementPattern.horizontalPull,
        rationale: 'Equilibra el trabajo de empuje fortaleciendo deltoide posterior y manguito rotador.',
      );
    }

    // 2. Cuádriceps sin compensación de cadena posterior / glúteo.
    if (hasQuads && !hasPosteriorChain) {
      tryAddCandidate(
        preferredIds: const <String>['banded_glute_bridge', 'lying_leg_curl'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.hamstringsGlutes &&
            e.fatigueLevel == FatigueLevel.low,
        rationale: 'Compensa la cadena posterior con baja fatiga lumbar tras trabajo dominante de rodilla.',
      );
    }

    // 3. Sesión sin trabajo de estabilización de core.
    if (!hasCore) {
      tryAddCandidate(
        preferredIds: const <String>['cable_pallof_press', 'forearm_plank'],
        predicate: (e) => e.movementPattern == MovementPattern.core,
        rationale: 'Añade estabilidad central anti-rotación / anti-extensión con baja fatiga.',
      );
    }

    // 4. Jalón sin empuje ligero o salud escapular.
    if (hasPull && !hasRearDeltBalance) {
      tryAddCandidate(
        preferredIds: const <String>['band_pull_apart', 'cable_face_pull'],
        predicate: (e) =>
            e.primaryMuscle == MuscleGroup.shoulders &&
            e.fatigueLevel == FatigueLevel.low,
        rationale: 'Refuerza control escapular y postura torácica al cerrar tu bloque de espalda.',
      );
    }

    // 5. Fallback equilibrado de baja fatiga si aún falta completar 1-2 sugerencias.
    if (suggestions.isEmpty) {
      tryAddCandidate(
        preferredIds: const <String>[
          'band_pull_apart',
          'forearm_plank',
          'banded_glute_bridge',
        ],
        predicate: (e) => e.fatigueLevel == FatigueLevel.low,
        rationale: 'Complemento ligero de baja fatiga para cerrar la sesión con buen balance articular.',
      );
    }

    return List<ComplementarySuggestion>.unmodifiable(suggestions);
  }

  Exercise? _firstWhereOrNull(
    List<Exercise> items,
    bool Function(Exercise e) test,
  ) {
    for (final item in items) {
      if (test(item)) {
        return item;
      }
    }
    return null;
  }
}
