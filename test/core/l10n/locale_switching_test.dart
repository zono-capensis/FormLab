import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/app.dart';
import 'package:formlab/core/l10n/locale_controller.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('LocaleController persists language selection in SharedPreferences', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final controller = LocaleController();
    await controller.loadSavedLocale();
    expect(controller.option, AppLocaleOption.system);
    expect(controller.locale, isNull);

    await controller.setLocaleOption(AppLocaleOption.english);
    expect(controller.option, AppLocaleOption.english);
    expect(controller.locale, const Locale('en'));

    // Reload with a fresh controller instance to verify persistence.
    final reloaded = LocaleController();
    await reloaded.loadSavedLocale();
    expect(reloaded.option, AppLocaleOption.english);
    expect(reloaded.locale, const Locale('en'));
  });

  testWidgets('FormLabApp switches live between Spanish and English from Settings', (
    tester,
  ) async {
    final localeController = LocaleController(
      initialOption: AppLocaleOption.spanish,
      useInMemoryStore: true,
    );

    await tester.pumpWidget(
      FormLabApp(
        themeController: ThemeController(),
        localeController: localeController,
      ),
    );
    await tester.pumpAndSettle();

    // Starts in Spanish.
    expect(find.text('Hoy'), findsWidgets);
    expect(find.text('Entreno'), findsOneWidget);
    expect(find.text('Movilidad'), findsOneWidget);
    expect(find.text('Progreso'), findsOneWidget);

    // Open Settings and switch language to English.
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('English'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // Settings updates immediately to English.
    expect(find.text('Settings'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Language'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('App language'), findsOneWidget);

    // Return to main shell and verify all 4 tabs updated to English.
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('Mobility'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Readiness Traffic Light'), findsOneWidget);
  });
}
