import 'package:material_ui/material_ui.dart';

import 'core/router/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

/// Widget raíz de la aplicación FormLab.
class FormLabApp extends StatelessWidget {
  const FormLabApp({
    super.key,
    required this.themeController,
  });

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'FormLab',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.themeMode,
          initialRoute: AppRoutes.home,
          onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
            settings,
            themeController: themeController,
          ),
        );
      },
    );
  }
}
