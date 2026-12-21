import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/theme/app_theme.dart';
import 'package:formlab/features/workout/data/exercise_repository.dart';
import 'package:formlab/features/workout/data/exercise_seed.dart';
import 'package:formlab/features/workout/domain/exercise.dart';
import 'package:formlab/features/workout/presentation/exercise_catalog_page.dart';
import 'package:formlab/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'ExerciseCatalogPage searches, filters and opens ExerciseDetailSheet',
    (tester) async {
      final repository = ExerciseRepository(
        fallbackExercises: initialExerciseSeed,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExerciseCatalogPage(repository: repository),
        ),
      );
      await tester.pumpAndSettle();

      // Shows catalog title and count pill.
      expect(find.text('Catálogo de ejercicios'), findsOneWidget);
      expect(find.text('${initialExerciseSeed.length}'), findsOneWidget);

      // Filter by muscle chip "Pecho".
      await tester.tap(find.widgetWithText(FilterChip, 'Pecho'));
      await tester.pumpAndSettle();
      expect(find.text('Press de banca plano con barra'), findsOneWidget);
      expect(find.text('Sentadilla trasera con barra'), findsNothing);

      // Search by name within filtered results.
      await tester.enterText(find.byType(TextField), 'inclinado');
      await tester.pumpAndSettle();
      expect(find.text('Press inclinado con mancuernas'), findsOneWidget);
      expect(find.text('Press de banca plano con barra'), findsNothing);

      // Tap exercise card to open ExerciseDetailSheet without leaving screen.
      await tester.tap(find.text('Press inclinado con mancuernas'));
      await tester.pumpAndSettle();

      expect(find.text('GUÍA DE POSTURA Y TÉCNICA'), findsOneWidget);
      expect(find.text(MovementPattern.horizontalPush.label), findsWidgets);

      // Scroll inside detail sheet to verify posture cues, common mistake and video button.
      final sheetScrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Claves posturales'),
        200,
        scrollable: sheetScrollable,
      );
      expect(find.text('Claves posturales'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Error común a evitar'),
        200,
        scrollable: sheetScrollable,
      );
      expect(find.text('Error común a evitar'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Ver video de técnica'),
        200,
        scrollable: sheetScrollable,
      );
      expect(find.text('Ver video de técnica'), findsOneWidget);
    },
  );
}
