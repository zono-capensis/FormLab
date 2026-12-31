import '../../../core/profile/user_body_profile.dart';
import '../data/mesocycle_repository.dart';
import '../data/routine_repository.dart';
import 'exercise.dart';
import 'exercise_adaptation_service.dart';
import 'exercise_equivalence_service.dart';
import 'mesocycle.dart';
import 'preset_program.dart';
import 'routine.dart';

/// Sustitución automática de bajo impacto aplicada a un ejercicio del programa.
class ProgramExerciseSubstitution {
  const ProgramExerciseSubstitution({
    required this.dayIndex,
    required this.dayName,
    required this.original,
    required this.replacement,
    required this.reasonSummary,
  });

  final int dayIndex;
  final String dayName;
  final Exercise original;
  final Exercise replacement;
  final String reasonSummary;
}

/// Vista previa construida y lista para activar un programa prediseñado.
class PresetProgramActivationPlan {
  const PresetProgramActivationPlan({
    required this.program,
    required this.routine,
    required this.mesocycle,
    required this.substitutions,
    required this.jointSafeApplied,
  });

  final PresetProgram program;
  final Routine routine;
  final Mesocycle mesocycle;
  final List<ProgramExerciseSubstitution> substitutions;
  final bool jointSafeApplied;

  bool get hasSubstitutions => substitutions.isNotEmpty;
}

/// Resultado persistido tras activar un programa en SQLite.
class PresetProgramActivationResult {
  const PresetProgramActivationResult({
    required this.routineId,
    required this.mesocycle,
    required this.substitutionsCount,
  });

  final int routineId;
  final Mesocycle mesocycle;
  final int substitutionsCount;
}

/// Servicio encargado de adaptar un [PresetProgram] al perfil articular del
/// usuario mediante [ExerciseEquivalenceService] y activarlo en SQLite creando
/// su [Routine] y [Mesocycle] compatibles con [ProgressionEngineService].
class PresetProgramService {
  const PresetProgramService({
    this.equivalenceService = const ExerciseEquivalenceService(),
  });

  final ExerciseEquivalenceService equivalenceService;

  /// Determina cuántos ejercicios de [program] se beneficiarían de sustitución
  /// de bajo impacto articular según el catálogo actual.
  int countHighImpactExercises(PresetProgram program, List<Exercise> catalog) {
    final byId = <String, Exercise>{for (final e in catalog) e.id: e};
    var count = 0;
    for (final day in program.days) {
      for (final item in day.exercises) {
        final ex = byId[item.exerciseId];
        if (ex != null && _needsJointSafeSwap(ex)) {
          count++;
        }
      }
    }
    return count;
  }

  /// Construye la vista previa completa de [Routine] + [Mesocycle] aplicando
  /// sustituciones de bajo impacto con [ExerciseEquivalenceService] si aplica.
  PresetProgramActivationPlan buildPlan({
    required PresetProgram program,
    required List<Exercise> catalog,
    UserBodyProfile bodyProfile = const UserBodyProfile(),
    bool? applyJointSafeAdaptations,
    String languageCode = 'es',
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final shouldAdapt =
        applyJointSafeAdaptations ?? bodyProfile.shouldProtectJoints;
    final byId = <String, Exercise>{for (final e in catalog) e.id: e};
    final substitutions = <ProgramExerciseSubstitution>[];
    final builtDays = <RoutineDay>[];

    for (final day in program.days) {
      final dayName = day.localizedName(languageCode);
      final reservedIdsInDay = <String>{
        for (final item in day.exercises) item.exerciseId,
      };
      final routineExercises = <RoutineExercise>[];

      for (var i = 0; i < day.exercises.length; i++) {
        final spec = day.exercises[i];
        var resolved = byId[spec.exerciseId];

        if (resolved != null && shouldAdapt && _needsJointSafeSwap(resolved)) {
          final candidates = equivalenceService.findEquivalents(
            current: resolved,
            catalog: catalog,
            reason: SwapReason.kneeFriendly,
            excludeExerciseIds: reservedIdsInDay,
            preferredEnvironment: resolved.environment,
            jointSafeMode: true,
            bodyProfile: bodyProfile,
            languageCode: languageCode,
            limit: 5,
          );
          final safePick =
              candidates.where((eq) => eq.isLowImpact).firstOrNull ??
              candidates
                  .where(
                    (eq) =>
                        eq.exercise.impactLevel != ImpactLevel.high &&
                        !eq.exercise.hasHighKneeLoad,
                  )
                  .firstOrNull;
          if (safePick != null) {
            substitutions.add(
              ProgramExerciseSubstitution(
                dayIndex: day.dayIndex,
                dayName: dayName,
                original: resolved,
                replacement: safePick.exercise,
                reasonSummary: safePick.reasonSummary,
              ),
            );
            resolved = safePick.exercise;
          }
        }

        final exerciseId = resolved?.id ?? spec.exerciseId;
        reservedIdsInDay.add(exerciseId);

        routineExercises.add(
          RoutineExercise(
            dayIndex: day.dayIndex,
            dayName: dayName,
            exerciseId: exerciseId,
            orderIndex: i,
            targetSets: spec.targetSets,
            targetReps: spec.targetRepsLabel,
            targetRepMin: spec.targetRepMin,
            targetRepMax: spec.targetRepMax,
            weightIncrementKg:
                spec.weightIncrementKg ??
                RoutineExercise.defaultWeightIncrementFor(resolved),
            restSeconds: spec.restSeconds,
            exercise: resolved,
          ),
        );
      }

      builtDays.add(
        RoutineDay(
          dayIndex: day.dayIndex,
          dayName: dayName,
          exercises: List<RoutineExercise>.unmodifiable(routineExercises),
        ),
      );
    }

    final programName = program.localizedName(languageCode);
    final routine = Routine(
      name: programName,
      description:
          '${program.localizedDescription(languageCode)} '
          '(${program.targetRirRange} · ${program.durationWeeks}w)',
      goal: program.goal,
      daysPerWeek: program.daysPerWeek,
      estimatedMinutes: program.estimatedMinutes,
      isGenerated: true,
      createdAt: timestamp,
      days: List<RoutineDay>.unmodifiable(builtDays),
    );

    final mesocycle = Mesocycle(
      name: programName,
      totalWeeks: program.durationWeeks,
      currentWeek: 1,
      includeDeloadWeek: program.includeDeloadWeek,
      startDate: timestamp,
      isActive: true,
      notes:
          '${program.id} · ${program.targetRirRange} · '
          '${program.localizedProgressionSummary(languageCode)}',
    );

    return PresetProgramActivationPlan(
      program: program,
      routine: routine,
      mesocycle: mesocycle,
      substitutions: List<ProgramExerciseSubstitution>.unmodifiable(
        substitutions,
      ),
      jointSafeApplied: shouldAdapt,
    );
  }

  /// Activa el programa guardando la rutina y configurando el mesociclo activo
  /// en SQLite para que `ProgressionEngineService` controle la doble progresión
  /// y la semana de descarga.
  Future<PresetProgramActivationResult> activateProgram({
    required PresetProgramActivationPlan plan,
    required RoutineRepository routineRepository,
    required MesocycleRepository mesocycleRepository,
  }) async {
    final routineId = await routineRepository.saveRoutine(plan.routine);
    final mesocycleId = await mesocycleRepository.saveMesocycle(plan.mesocycle);
    final savedMesocycle = plan.mesocycle.copyWith(id: mesocycleId);
    return PresetProgramActivationResult(
      routineId: routineId,
      mesocycle: savedMesocycle,
      substitutionsCount: plan.substitutions.length,
    );
  }

  bool _needsJointSafeSwap(Exercise exercise) {
    return exercise.impactLevel == ImpactLevel.high || exercise.hasHighKneeLoad;
  }
}
