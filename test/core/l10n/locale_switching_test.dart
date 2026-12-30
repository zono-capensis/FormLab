import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/app.dart';
import 'package:formlab/core/l10n/locale_controller.dart';
import 'package:formlab/core/theme/theme_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'LocaleController persists language selection in SharedPreferences',
    () async {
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
    },
  );

  testWidgets(
    'FormLabApp switches live between Spanish and English from Settings tab',
    (tester) async {
      final localeController = LocaleController(
        initialOption: AppLocaleOption.spanish,
        useInMemoryStore: true,
      );

      await tester.pumpWidget(
        FormLabApp(
          themeController: ThemeController(useInMemoryStore: true),
          localeController: localeController,
        ),
      );
      await tester.pumpAndSettle();

      // Starts in Spanish with 5 tabs.
      expect(find.text('Hoy'), findsWidgets);
      expect(find.text('Entreno'), findsOneWidget);
      expect(find.text('Movilidad'), findsOneWidget);
      expect(find.text('Progreso'), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);

      // Switch to Settings bottom tab and choose English.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Ajustes'),
        ),
      );
      await tester.pumpAndSettle();

      final settingsScrollable = find
          .descendant(
            of: find.byType(IndexedStack),
            matching: find.byType(Scrollable),
          )
          .last;

      await tester.scrollUntilVisible(
        find.text('English'),
        150,
        scrollable: settingsScrollable,
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      // Settings tab and navigation labels update immediately to English.
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('App language'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Workout'), findsOneWidget);
      expect(find.text('Mobility'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);

      // Switch back to Today tab and verify localized content.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Today'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Readiness Traffic Light'), findsOneWidget);
    },
  );
}
