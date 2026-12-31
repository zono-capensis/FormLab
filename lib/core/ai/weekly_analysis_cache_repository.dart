import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import 'gemini_coach_service.dart';

/// Caché local ligera para el último análisis semanal generado por Gemini.
///
/// Evita consumir tokens repetidamente al abrir la pestaña `Progress`.
class WeeklyAnalysisCacheRepository {
  WeeklyAnalysisCacheRepository({
    WeeklyAiAnalysis? inMemoryCache,
    bool useInMemoryStore = false,
  }) : _useInMemoryStore = useInMemoryStore || inMemoryCache != null,
       _inMemoryCache = inMemoryCache;

  static const String _cachePrefKey = 'formlab_weekly_ai_analysis_cache_v1';

  final bool _useInMemoryStore;
  WeeklyAiAnalysis? _inMemoryCache;

  Future<WeeklyAiAnalysis?> loadCachedAnalysis() async {
    if (_useInMemoryStore) {
      return _inMemoryCache;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cachePrefKey);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return WeeklyAiAnalysis.fromJson(decoded);
    } catch (e, st) {
      logAppError('WeeklyAnalysisCacheRepository.loadCachedAnalysis', e, st);
      return null;
    }
  }

  Future<void> saveAnalysis(WeeklyAiAnalysis analysis) async {
    if (_useInMemoryStore) {
      _inMemoryCache = analysis;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachePrefKey, jsonEncode(analysis.toJson()));
    } catch (e, st) {
      logAppError('WeeklyAnalysisCacheRepository.saveAnalysis', e, st);
    }
  }

  Future<void> clearCache() async {
    if (_useInMemoryStore) {
      _inMemoryCache = null;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cachePrefKey);
    } catch (e, st) {
      logAppError('WeeklyAnalysisCacheRepository.clearCache', e, st);
    }
  }
}
