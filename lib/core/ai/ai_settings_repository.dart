import 'package:shared_preferences/shared_preferences.dart';

/// Almacenamiento local para la API Key personal de Gemini (BYOK).
///
/// La clave nunca se incluye en el código fuente y permanece únicamente
/// en el dispositivo del usuario.
class AiSettingsRepository {
  AiSettingsRepository({
    String? inMemoryApiKey,
    bool useInMemoryStore = false,
  }) : _useInMemoryStore = useInMemoryStore || inMemoryApiKey != null,
       _inMemoryApiKey = inMemoryApiKey;

  static const String _geminiApiKeyPref = 'formlab_gemini_api_key';

  final bool _useInMemoryStore;
  String? _inMemoryApiKey;

  Future<String?> getGeminiApiKey() async {
    if (_useInMemoryStore) {
      return _normalizeKey(_inMemoryApiKey);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return _normalizeKey(prefs.getString(_geminiApiKeyPref));
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasGeminiApiKey() async {
    final key = await getGeminiApiKey();
    return key != null && key.isNotEmpty;
  }

  Future<void> saveGeminiApiKey(String apiKey) async {
    final normalized = _normalizeKey(apiKey);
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

  String? _normalizeKey(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
