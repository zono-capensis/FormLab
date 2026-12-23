import 'package:shared_preferences/shared_preferences.dart';

/// Almacenamiento local para la API Key personal de Gemini (BYOK) y el modelo
/// seleccionado dinámicamente desde `listModels`.
///
/// La clave nunca se incluye en el código fuente y permanece únicamente
/// en el dispositivo del usuario.
class AiSettingsRepository {
  AiSettingsRepository({
    String? inMemoryApiKey,
    String? inMemoryModel,
    bool useInMemoryStore = false,
  }) : _useInMemoryStore =
           useInMemoryStore || inMemoryApiKey != null || inMemoryModel != null,
       _inMemoryApiKey = inMemoryApiKey,
       _inMemoryModel = inMemoryModel;

  static const String _geminiApiKeyPref = 'formlab_gemini_api_key';
  static const String _geminiModelPref = 'formlab_gemini_selected_model';

  final bool _useInMemoryStore;
  String? _inMemoryApiKey;
  String? _inMemoryModel;

  Future<String?> getGeminiApiKey() async {
    if (_useInMemoryStore) {
      return _normalizeValue(_inMemoryApiKey);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return _normalizeValue(prefs.getString(_geminiApiKeyPref));
    } catch (_) {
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
    final prefs = await SharedPreferences.getInstance();
    if (normalized == null) {
      await prefs.remove(_geminiApiKeyPref);
    } else {
      await prefs.setString(_geminiApiKeyPref, normalized);
    }
  }

  Future<void> clearGeminiApiKey() async {
    if (_useInMemoryStore) {
      _inMemoryApiKey = null;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_geminiApiKeyPref);
  }

  Future<String?> getSelectedGeminiModel() async {
    if (_useInMemoryStore) {
      return _normalizeValue(_inMemoryModel);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return _normalizeValue(prefs.getString(_geminiModelPref));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSelectedGeminiModel(String? modelId) async {
    final normalized = _normalizeValue(modelId);
    if (_useInMemoryStore) {
      _inMemoryModel = normalized;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (normalized == null) {
      await prefs.remove(_geminiModelPref);
    } else {
      await prefs.setString(_geminiModelPref, normalized);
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
