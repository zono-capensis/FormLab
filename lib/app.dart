import 'package:material_ui/material_ui.dart';

import 'core/l10n/locale_controller.dart';
import 'core/router/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'l10n/app_localizations.dart';

/// Widget raíz de la aplicación FormLab con soporte reactivo de tema e idioma (EN/ES).
class FormLabApp extends StatelessWidget {
  FormLabApp({
    super.key,
    required this.themeController,
    LocaleController? localeController,
  }) : localeController = localeController ?? LocaleController();

  final ThemeController themeController;
  final LocaleController localeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        themeController,
        localeController,
      ]),
      builder: (context, _) {
        return MaterialApp(
          title: 'FormLab',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.themeMode,
          locale: localeController.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          initialRoute: AppRoutes.home,
          onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
            settings,
            themeController: themeController,
            localeController: localeController,
          ),
        );
      },
    );
  }
}
