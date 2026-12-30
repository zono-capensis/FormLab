import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/domain/routine_generator_service.dart';

void main() {
  const generator = RoutineGeneratorService();

  test(
    'selects correct split for 2, 3, 4 and 5 days without same-day duplicates',
    () {
      for (final days in RoutineGeneratorService.supportedDays) {
        final routine = generator.generate(
          catalog: initialExerciseSeed,
          config: RoutineGeneratorConfig(
            daysPerWeek: days,
            estimatedMinutes: 60,
            goal: RoutineGoal.recomposition,
            equipmentOptions: const <GeneratorEquipmentOption>{
              GeneratorEquipmentOption.fullGym,
            },
          ),
        );

        expect(routine.isGenerated, isTrue);
        expect(routine.daysPerWeek, days);
        expect(routine.days, hasLength(days));

        for (final day in routine.days) {
          final ids = day.exercises.map((e) => e.exerciseId).toList();
          expect(
            ids.toSet().length,
            ids.length,
            reason: 'No duplicates in ${day.dayName}',
          );
          expect(day.exercises.length, 6);
        }

        if (days == 2 || days == 3) {
          expect(routine.days.first.dayName, contains('Full Body'));
        } else if (days == 4) {
          expect(routine.days[0].dayName, 'Torso A');
          expect(routine.days[1].dayName, 'Pierna A');
          expect(routine.days[2].dayName, 'Torso B');
          expect(routine.days[3].dayName, 'Pierna B');
        } else {
          expect(routine.days[0].dayName, contains('Push'));
          expect(routine.days[1].dayName, contains('Pull'));
          expect(routine.days[2].dayName, contains('Legs'));
        }
      }
    },
  );

  test('adjusts exercise volume by session duration and reps/rest by goal', () {
    final shortStrength = generator.generate(
      catalog: initialExerciseSeed,
      config: const RoutineGeneratorConfig(
        daysPerWeek: 3,
        estimatedMinutes: 30,
        goal: RoutineGoal.strength,
        equipmentOptions: <GeneratorEquipmentOption>{
          GeneratorEquipmentOption.fullGym,
        },
      ),
    );

    final longHypertrophy = generator.generate(
      catalog: initialExerciseSeed,
      config: const RoutineGeneratorConfig(
        daysPerWeek: 3,
        estimatedMinutes: 75,
        goal: RoutineGoal.hypertrophy,
        equipmentOptions: <GeneratorEquipmentOption>{
          GeneratorEquipmentOption.fullGym,
        },
      ),
    );

    expect(shortStrength.days.first.exercises.length, 4);
    expect(longHypertrophy.days.first.exercises.length, 7);
    expect(shortStrength.totalSets, lessThan(longHypertrophy.totalSets));

    final strengthCompound = shortStrength.days.first.exercises.first;
    final hypertrophyCompound = longHypertrophy.days.first.exercises.first;

    expect(strengthCompound.targetReps, '4-6');
    expect(
      strengthCompound.restSeconds,
      greaterThan(hypertrophyCompound.restSeconds),
    );
    expect(hypertrophyCompound.targetReps, '8-10');
  });

  test('respects selected equipment and covers multiple movement patterns', () {
    final dumbbellBodyweight = generator.generate(
      catalog: initialExerciseSeed,
      config: const RoutineGeneratorConfig(
        daysPerWeek: 3,
        estimatedMinutes: 45,
        goal: RoutineGoal.recomposition,
        equipmentOptions: <GeneratorEquipmentOption>{
          GeneratorEquipmentOption.dumbbells,
          GeneratorEquipmentOption.bodyweight,
        },
      ),
    );

    final dayOne = dumbbellBodyweight.days.first;
    final patterns = dayOne.exercises
        .map((e) => e.exercise!.movementPattern)
        .toSet();

    expect(patterns.length, greaterThanOrEqualTo(3));
    expect(
      dayOne.exercises.any(
        (e) =>
            e.exercise!.equipment == EquipmentType.dumbbells ||
            e.exercise!.equipment == EquipmentType.bodyweight,
      ),
      isTrue,
    );
  });
}
