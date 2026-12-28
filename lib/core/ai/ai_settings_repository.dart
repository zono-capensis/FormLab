import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';

/// Abstracción ligera para el almacén cifrado (inyectable en pruebas).
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class _FlutterSecureKeyValueStore implements SecureKeyValueStore {
  _FlutterSecureKeyValueStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Almacenamiento local para la API Key personal de Gemini (BYOK) usando
/// `FlutterSecureStorage` (con migración silenciosa única desde `SharedPreferences`)
/// y el modelo seleccionado dinámicamente desde `listModels`.
///
/// La clave nunca se incluye en el código fuente y permanece únicamente
/// en el almacenamiento cifrado del dispositivo del usuario.
class AiSettingsRepository {
  AiSettingsRepository({
    String? inMemoryApiKey,
    String? inMemoryModel,
    bool useInMemoryStore = false,
    SecureKeyValueStore? secureStore,
    FlutterSecureStorage? flutterSecureStorage,
  }) : _useInMemoryStore =
           useInMemoryStore || inMemoryApiKey != null || inMemoryModel != null,
       _inMemoryApiKey = inMemoryApiKey,
       _inMemoryModel = inMemoryModel,
       _secureStore =
           secureStore ??
           _FlutterSecureKeyValueStore(
             flutterSecureStorage ?? const FlutterSecureStorage(),
           );

  static const String legacyGeminiApiKeyPref = 'formlab_gemini_api_key';
  static const String secureGeminiApiKeyKey = 'formlab_gemini_api_key_secure';
  static const String _geminiModelPref = 'formlab_gemini_selected_model';

  final bool _useInMemoryStore;
  final SecureKeyValueStore _secureStore;
  String? _inMemoryApiKey;
  String? _inMemoryModel;

  Future<String?> getGeminiApiKey() async {
    if (_useInMemoryStore) {
      return _normalizeValue(_inMemoryApiKey);
    }
    try {
      final secureValue = _normalizeValue(
        await _secureStore.read(secureGeminiApiKeyKey),
      );
      if (secureValue != null) {
        return secureValue;
      }

      // Migración silenciosa de una sola vez desde SharedPreferences -> SecureStorage.
      final prefs = await SharedPreferences.getInstance();
      final legacyValue = _normalizeValue(
        prefs.getString(legacyGeminiApiKeyPref),
      );
      if (legacyValue != null) {
        await _secureStore.write(secureGeminiApiKeyKey, legacyValue);
        await prefs.remove(legacyGeminiApiKeyPref);
        return legacyValue;
      }
      return null;
    } catch (e, st) {
      logAppError('AiSettingsRepository.getGeminiApiKey', e, st);
      return null;
    }
  }

  Future<bool> hasGeminiApiKey() async {
    final key = await getGeminiApiKey();
    return key != null && key.isNotEmpty;
  }

  Future<void> saveGeminiApiKey(String apiKey) async {
    final normalized = _normalizeValue(apiKey);
    if (_useInMemoryStore) {
      _inMemoryApiKey = normalized;
      return;
    }
    try {
      if (normalized == null) {
        await _secureStore.delete(secureGeminiApiKeyKey);
      } else {
        await _secureStore.write(secureGeminiApiKeyKey, normalized);
      }
      // Garantiza que no quede ninguna copia sin cifrar en SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(legacyGeminiApiKeyPref)) {
        await prefs.remove(legacyGeminiApiKeyPref);
      }
    } catch (e, st) {
      logAppError('AiSettingsRepository.saveGeminiApiKey', e, st);
    }
  }

  Future<void> clearGeminiApiKey() async {
    if (_useInMemoryStore) {
      _inMemoryApiKey = null;
      return;
    }
    try {
      await _secureStore.delete(secureGeminiApiKeyKey);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(legacyGeminiApiKeyPref);
    } catch (e, st) {
      logAppError('AiSettingsRepository.clearGeminiApiKey', e, st);
    }
  }

  Future<String?> getSelectedGeminiModel() async {
    if (_useInMemoryStore) {
      return _normalizeValue(_inMemoryModel);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return _normalizeValue(prefs.getString(_geminiModelPref));
    } catch (e, st) {
      logAppError('AiSettingsRepository.getSelectedGeminiModel', e, st);
      return null;
    }
  }

  Future<void> saveSelectedGeminiModel(String? modelId) async {
    final normalized = _normalizeValue(modelId);
    if (_useInMemoryStore) {
      _inMemoryModel = normalized;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (normalized == null) {
        await prefs.remove(_geminiModelPref);
      } else {
        await prefs.setString(_geminiModelPref, normalized);
      }
    } catch (e, st) {
      logAppError('AiSettingsRepository.saveSelectedGeminiModel', e, st);
    }
  }

  String? _normalizeValue(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
