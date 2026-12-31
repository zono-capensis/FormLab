import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import '../widget/home_widget_sync_service.dart';

/// Preferencia de idioma elegible por el usuario en Ajustes.
enum AppLocaleOption {
  system('system'),
  spanish('es'),
  english('en');

  const AppLocaleOption(this.storageValue);

  final String storageValue;

  Locale? toLocale() {
    return switch (this) {
      AppLocaleOption.system => null,
      AppLocaleOption.spanish => const Locale('es'),
      AppLocaleOption.english => const Locale('en'),
    };
  }

  static AppLocaleOption fromStorage(String? value) {
    return switch (value) {
      'es' => AppLocaleOption.spanish,
      'en' => AppLocaleOption.english,
      _ => AppLocaleOption.system,
    };
  }
}

/// Controlador reactivo de idioma con persistencia local en `shared_preferences`.
class LocaleController extends ChangeNotifier {
  LocaleController({
    AppLocaleOption initialOption = AppLocaleOption.system,
    this._useInMemoryStore = false,
  }) : _option = initialOption;

  static const String _localePrefKey = 'formlab_app_locale';

  final bool _useInMemoryStore;
  AppLocaleOption _option;

  AppLocaleOption get option => _option;
  Locale? get locale => _option.toLocale();

  /// Carga la preferencia de idioma guardada en `shared_preferences`.
  Future<void> loadSavedLocale() async {
    if (_useInMemoryStore) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final parsed = AppLocaleOption.fromStorage(
        prefs.getString(_localePrefKey),
      );
      if (parsed != _option) {
        _option = parsed;
        notifyListeners();
      }
    } catch (e, st) {
      logAppError('LocaleController.loadSavedLocale', e, st);
    }
  }

  /// Actualiza el idioma al instante y guarda la preferencia localmente.
  Future<void> setLocaleOption(AppLocaleOption next) async {
    if (next == _option) {
      return;
    }
    _option = next;
    notifyListeners();

    if (_useInMemoryStore) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localePrefKey, next.storageValue);
    } catch (e, st) {
      logAppError('LocaleController.setLocaleOption', e, st);
    }

    unawaited(
      HomeWidgetSyncService.instance.syncFromLocalData(
        languageCode: next.toLocale()?.languageCode,
      ),
    );
  }
}
