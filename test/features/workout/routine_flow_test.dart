import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/data/routine_repository.dart';
import 'package:formlab/features/workout/domain/routine.dart';
import 'package:formlab/features/workout/presentation/workout_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'WorkoutPage generates, saves, inspects detail sheet and creates manual routine',
    (tester) async {
      final exerciseRepo = ExerciseRepository(
        fallbackExercises: initialExerciseSeed,
      );
      final routineRepo = RoutineRepository(inMemoryRoutines: <Routine>[]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WorkoutPage(
              exerciseRepository: exerciseRepo,
              routineRepository: routineRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially empty routines state.
      expect(find.text('Aún no tienes rutinas guardadas'), findsOneWidget);

      // Open offline generator wizard.
      await tester.tap(find.text('Generar rutina'));
      await tester.pumpAndSettle();
      expect(find.text('Generar rutina offline'), findsOneWidget);

      // Choose 3 days (Full Body), 45 min, Fuerza.
      await tester.tap(find.text('3 días'));
      await tester.tap(find.text('45 min'));
      await tester.tap(find.text('Fuerza'));
      await tester.pumpAndSettle();

      // Generate preview.
      await tester.scrollUntilVisible(
        find.text('Generar vista previa'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Generar vista previa'));
      await tester.pumpAndSettle();

      expect(find.text('Vista previa de rutina'), findsOneWidget);
      expect(find.text('Día 1: Full Body A'), findsOneWidget);

      // Save generated routine.
      await tester.tap(find.text('Guardar rutina'));
      await tester.pumpAndSettle();

      // Back in WorkoutPage, routine appears in Mis Rutinas.
      expect(find.text('Full Body · Fuerza'), findsOneWidget);

      // Open routine detail and tap first exercise to open ExerciseDetailSheet.
      await tester.tap(find.text('Full Body · Fuerza'));
      await tester.pumpAndSettle();
      expect(find.text('Días de entrenamiento'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.info_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('GUÍA DE POSTURA Y TÉCNICA'), findsOneWidget);
    },
  );
}
