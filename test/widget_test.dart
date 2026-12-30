import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/app.dart';
import 'package:formlab/core/l10n/locale_controller.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'FormLab renders 5 tabs with IndexedStack including Settings tab',
    (tester) async {
      final themeController = ThemeController(useInMemoryStore: true);
      final localeController = LocaleController(
        initialOption: AppLocaleOption.spanish,
        useInMemoryStore: true,
      );

      await tester.pumpWidget(
        FormLabApp(
          themeController: themeController,
          localeController: localeController,
        ),
      );

      // Starts on Hoy with Readiness and Check-in cards visible.
      expect(find.byType(IndexedStack), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Semáforo de Readiness'), findsOneWidget);
      expect(find.text('Check-in matutino'), findsOneWidget);

      // Verify all 5 destinations exist in exact order.
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      final labels = navBar.destinations
          .map((d) => (d as NavigationDestination).label)
          .toList();
      expect(labels, <String>[
        'Hoy',
        'Entreno',
        'Movilidad',
        'Progreso',
        'Ajustes',
      ]);

      // Switch to Entreno tab and verify active session, cardio & routines access.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Entreno'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Entreno libre'), findsOneWidget);
      expect(find.text('Registrar Cardio'), findsOneWidget);
      expect(find.text('Mis Rutinas'), findsOneWidget);
      expect(find.text('Generar rutina'), findsOneWidget);
      expect(find.text('Crear manual'), findsOneWidget);

      // Switch to Movilidad tab.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Movilidad'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Micro-rutinas guiadas (5–8 min)'), findsOneWidget);

      // Switch to Progreso tab.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Progreso'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Volumen, 1RM y recuperación'), findsOneWidget);

      // Switch directly to dedicated Ajustes tab in NavigationBar.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Ajustes'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gemini API Key'), findsOneWidget);
      expect(find.text('Prueba'), findsOneWidget);

      final settingsScrollable = find
          .descendant(
            of: find.byType(IndexedStack),
            matching: find.byType(Scrollable),
          )
          .last;

      await tester.scrollUntilVisible(
        find.text('ChefLab'),
        200,
        scrollable: settingsScrollable,
      );
      expect(find.text('Macrolab'), findsOneWidget);
      expect(find.text('ChefLab'), findsOneWidget);

      // Scroll back up to switch theme mode to Light.
      await tester.scrollUntilVisible(
        find.text('Claro'),
        -200,
        scrollable: settingsScrollable,
      );
      await tester.tap(find.text('Claro'));
      await tester.pumpAndSettle();
      expect(themeController.themeMode, ThemeMode.light);
    },
  );
}
