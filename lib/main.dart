import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/l10n/locale_controller.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.instance;
  final themeController = ThemeController(database: database);
  final localeController = LocaleController();

  await Future.wait<void>(<Future<void>>[
    themeController.loadSavedTheme(),
    localeController.loadSavedLocale(),
  ]);

  runApp(
    FormLabApp(
      themeController: themeController,
      localeController: localeController,
    ),
  );
}
