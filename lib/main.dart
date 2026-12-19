import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.instance;
  final themeController = ThemeController(database: database);
  await themeController.loadSavedTheme();

  runApp(FormLabApp(themeController: themeController));
}
