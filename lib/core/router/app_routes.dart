import 'package:material_ui/material_ui.dart';

import '../../features/settings/presentation/settings_page.dart';
import '../theme/theme_controller.dart';
import 'main_shell.dart';

/// Definición centralizada de rutas de navegación de FormLab.
abstract final class AppRoutes {
  static const String home = '/';
  static const String settings = '/settings';

  static Route<dynamic> onGenerateRoute(
    RouteSettings routeSettings, {
    required ThemeController themeController,
  }) {
    switch (routeSettings.name) {
      case settings:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => SettingsPage(themeController: themeController),
        );
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const MainShell(),
        );
    }
  }
}
