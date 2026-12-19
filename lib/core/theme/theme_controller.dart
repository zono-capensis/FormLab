import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../database/database_tables.dart';

/// Controlador ligero de tema con persistencia local en SQLite.
class ThemeController extends ChangeNotifier {
  ThemeController({
    this._database,
    ThemeMode initialMode = ThemeMode.dark,
  }) : _themeMode = initialMode;

  final AppDatabase? _database;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Carga el tema guardado en `user_preferences` si existe.
  Future<void> loadSavedTheme() async {
    final db = _database;
    if (db == null) {
      return;
    }
    try {
      final stored = await db.getPreference(PreferenceKeys.themeMode);
      final parsed = _parseThemeMode(stored);
      if (parsed != null && parsed != _themeMode) {
        _themeMode = parsed;
        notifyListeners();
      }
    } catch (_) {
      // Si el almacenamiento aún no está disponible (p. ej. entorno de pruebas),
      // mantiene el tema por defecto sin interrumpir el arranque.
    }
  }

  /// Actualiza el modo de tema y lo persiste localmente.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) {
      return;
    }
    _themeMode = mode;
    notifyListeners();

    final db = _database;
    if (db == null) {
      return;
    }
    try {
      await db.setPreference(PreferenceKeys.themeMode, mode.name);
    } catch (_) {
      // Ignorado de forma segura en entornos sin plugin nativo SQLite.
    }
  }

  ThemeMode? _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
  }
}
