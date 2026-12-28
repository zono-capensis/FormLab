import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../database/database_tables.dart';
import '../logging/app_logger.dart';

/// Controlador reactivo de tema con valor predeterminado `ThemeMode.system`
/// y persistencia local en `shared_preferences` (con lectura de respaldo en SQLite).
class ThemeController extends ChangeNotifier {
  ThemeController({
    this._database,
    ThemeMode initialMode = ThemeMode.system,
    this._useInMemoryStore = false,
  }) : _themeMode = initialMode;

  static const String _themePrefKey = 'formlab_theme_mode';

  final AppDatabase? _database;
  final bool _useInMemoryStore;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Carga el tema guardado en `shared_preferences` (o migrado desde SQLite).
  Future<void> loadSavedTheme() async {
    if (_useInMemoryStore) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_themePrefKey);
      var parsed = _parseThemeMode(stored);

      if (parsed == null && _database != null) {
        final legacy = await _database.getPreference(PreferenceKeys.themeMode);
        parsed = _parseThemeMode(legacy);
        if (parsed != null) {
          await prefs.setString(_themePrefKey, parsed.name);
        }
      }

      if (parsed != null && parsed != _themeMode) {
        _themeMode = parsed;
        notifyListeners();
      }
    } catch (e, st) {
      logAppError('ThemeController.loadSavedTheme', e, st);
    }
  }

  /// Actualiza el modo de tema al instante y lo persiste en `shared_preferences`.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) {
      return;
    }
    _themeMode = mode;
    notifyListeners();

    if (_useInMemoryStore) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themePrefKey, mode.name);
    } catch (e, st) {
      logAppError('ThemeController.setThemeMode.prefs', e, st);
    }
    final db = _database;
    if (db != null) {
      try {
        await db.setPreference(PreferenceKeys.themeMode, mode.name);
      } catch (e, st) {
        logAppError('ThemeController.setThemeMode.db', e, st);
      }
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
