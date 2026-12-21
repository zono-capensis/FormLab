import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/app.dart';
import 'package:formlab/core/l10n/locale_controller.dart';
import 'package:formlab/core/theme/theme_controller.dart';

void main() {
  testWidgets('FormLab renders 4 tabs with IndexedStack and opens Settings', (
    tester,
  ) async {
    final themeController = ThemeController();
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

    // Switch to Entreno tab and verify active session, cardio & routines access.
    await tester.tap(find.text('Entreno'));
    await tester.pumpAndSettle();
    expect(find.text('Entreno libre'), findsOneWidget);
    expect(find.text('Registrar Cardio'), findsOneWidget);
    expect(find.text('Mis Rutinas'), findsOneWidget);
    expect(find.text('Generar rutina'), findsOneWidget);
    expect(find.text('Crear manual'), findsOneWidget);

    // Switch to Movilidad tab.
    await tester.tap(find.text('Movilidad'));
    await tester.pumpAndSettle();
    expect(find.text('Micro-rutinas guiadas (5–8 min)'), findsOneWidget);

    // Switch to Progreso tab.
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    expect(find.text('Volumen, 1RM y recuperación'), findsOneWidget);

    // Open Settings screen from AppBar action.
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Gemini API Key'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('ChefLab'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Macrolab'), findsOneWidget);
    expect(find.text('ChefLab'), findsOneWidget);

    // Scroll back up to switch theme mode to Light.
    await tester.scrollUntilVisible(
      find.text('Claro'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();
    expect(themeController.themeMode, ThemeMode.light);
  });
}
