import 'dart:convert';

import 'package:flutter/services.dart';

import '../logging/app_logger.dart';
import '../profile/user_body_profile.dart';

/// Contrato JSON / Deep Link de perfil biométrico importado desde **MacroLab**.
///
/// Todos los campos son opcionales/nullable para mantener 100% compatibilidad
/// hacia atrás con payloads antiguos de MacroLab.
class MacroLabProfilePayload {
  const MacroLabProfilePayload({
    this.source = 'macrolab',
    this.schemaVersion = 1,
    this.bodyWeightKg,
    this.heightCm,
    this.bodyFatPercent,
    this.goal,
    this.muscleLevel,
    this.updatedAt,
  });

  final String source;
  final int schemaVersion;
  final double? bodyWeightKg;
  final double? heightCm;
  final double? bodyFatPercent;
  final TrainingGoal? goal;
  final MuscleLevel? muscleLevel;
  final DateTime? updatedAt;

  bool get hasAnyBiometricField =>
      bodyWeightKg != null ||
      heightCm != null ||
      bodyFatPercent != null ||
      goal != null ||
      muscleLevel != null;

  Map<String, Object?> toJsonMap() {
    return <String, Object?>{
      'source': source,
      'schemaVersion': schemaVersion,
      if (bodyWeightKg != null) 'bodyWeightKg': bodyWeightKg,
      if (heightCm != null) 'heightCm': heightCm,
      if (bodyFatPercent != null) 'bodyFatPercent': bodyFatPercent,
      if (goal != null) 'goal': goal!.storageValue,
      if (muscleLevel != null) 'muscleLevel': muscleLevel!.storageValue,
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  /// Construye un Deep Link estándar `formlab://profile?...` para interoperabilidad.
  Uri toDeepLinkUri() {
    return Uri(
      scheme: 'formlab',
      host: 'profile',
      queryParameters: <String, String>{
        if (bodyWeightKg != null) 'weight': bodyWeightKg!.toStringAsFixed(1),
        if (heightCm != null) 'height': heightCm!.toStringAsFixed(1),
        if (bodyFatPercent != null) 'bf': bodyFatPercent!.toStringAsFixed(1),
        if (goal != null) 'goal': goal!.storageValue,
        if (muscleLevel != null) 'muscle_level': muscleLevel!.storageValue,
        if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      },
    );
  }
}

/// Vista previa de importación que detecta si los datos locales son más recientes.
class MacroLabImportPreview {
  const MacroLabImportPreview({
    required this.payload,
    required this.mergedProfile,
    required this.localIsNewer,
  });

  final MacroLabProfilePayload payload;
  final UserBodyProfile mergedProfile;
  final bool localIsNewer;
}

/// Servicio de sincronización biométrica **MacroLab → FormLab** vía JSON o Deep Link
/// (`formlab://profile?weight=...&height=...&bf=...&goal=...`).
class MacroLabProfileSyncService {
  MacroLabProfileSyncService({
    MethodChannel? deepLinkChannel,
  }) : _deepLinkChannel =
           deepLinkChannel ?? const MethodChannel(deepLinkChannelName);

  static const String deepLinkChannelName =
      'com.zonocapensis.formlab/deep_links';

  final MethodChannel _deepLinkChannel;

  /// Parsea un texto que puede ser tanto un JSON de MacroLab como una URI `formlab://profile?...`.
  MacroLabProfilePayload? parseInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.toLowerCase().startsWith('formlab://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null) {
        return parseDeepLink(uri);
      }
      return null;
    }
    return parseJson(trimmed);
  }

  /// Parsea un JSON de perfil de MacroLab (soportando payloads v1.6 y legacy).
  MacroLabProfilePayload? parseJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return parseJsonMap(decoded);
    } catch (e, st) {
      logAppError('MacroLabProfileSyncService.parseJson', e, st);
      return null;
    }
  }

  /// Parsea un mapa JSON ya decodificado, aceptando claves en raíz o dentro de `profile`/`user`.
  MacroLabProfilePayload? parseJsonMap(Map<String, dynamic> map) {
    final nestedProfile = map['profile'] is Map<String, dynamic>
        ? map['profile'] as Map<String, dynamic>
        : map['user'] is Map<String, dynamic>
            ? map['user'] as Map<String, dynamic>
            : null;
    final data = nestedProfile ?? map;

    final source =
        (map['source'] as String?)?.trim().isNotEmpty == true
            ? (map['source'] as String).trim()
            : 'macrolab';
    final schemaVersion = _parseInt(map['schemaVersion']) ?? 1;

    final weight = _parsePositiveDouble(
      data['bodyWeightKg'] ??
          data['weightKg'] ??
          data['weight_kg'] ??
          data['weight'] ??
          data['pesoKg'],
      min: 25,
      max: 350,
    );
    final height = _parsePositiveDouble(
      data['heightCm'] ??
          data['height_cm'] ??
          data['height'] ??
          data['alturaCm'],
      min: 100,
      max: 250,
    );
    final bodyFat = _parsePositiveDouble(
      data['bodyFatPercent'] ??
          data['body_fat_percent'] ??
          data['bodyFat'] ??
          data['bf'] ??
          data['grasaCorporal'],
      min: 3,
      max: 65,
    );
    final goal = TrainingGoal.fromStorage(
      (data['goal'] ?? data['trainingGoal'] ?? data['objetivo'])?.toString(),
    );
    final muscleLevel = MuscleLevel.fromStorage(
      (data['muscleLevel'] ?? data['muscle_level'] ?? data['nivelMuscular'])
          ?.toString(),
    );
    final updatedAt = _parseDateTime(
      data['updatedAt'] ??
          data['updated_at'] ??
          map['updatedAt'] ??
          map['updated_at'],
    );

    final payload = MacroLabProfilePayload(
      source: source,
      schemaVersion: schemaVersion,
      bodyWeightKg: weight,
      heightCm: height,
      bodyFatPercent: bodyFat,
      goal: goal,
      muscleLevel: muscleLevel,
      updatedAt: updatedAt,
    );

    // Acepta también un JSON legacy con `source: macrolab` aunque traiga campos
    // parciales, pero rechaza objetos completamente ajenos sin ningún campo útil.
    if (!payload.hasAnyBiometricField &&
        source.toLowerCase() != 'macrolab') {
      return null;
    }
    return payload;
  }

  /// Parsea un Deep Link `formlab://profile?weight=...&height=...&bf=...&goal=...`.
  MacroLabProfilePayload? parseDeepLink(Uri uri) {
    if (uri.scheme.toLowerCase() != 'formlab') {
      return null;
    }
    final hostOrPath = uri.host.isNotEmpty
        ? uri.host.toLowerCase()
        : uri.path.replaceAll('/', '').toLowerCase();
    if (hostOrPath != 'profile' && hostOrPath != 'sync') {
      return null;
    }

    final params = uri.queryParameters;

    // Permite recibir un `payload` JSON URL-encoded o Base64 dentro del deep link.
    final rawPayloadParam = params['payload'];
    if (rawPayloadParam != null && rawPayloadParam.trim().isNotEmpty) {
      final direct = parseJson(rawPayloadParam);
      if (direct != null) {
        return direct;
      }
      try {
        final decodedBase64 = utf8.decode(base64Url.decode(rawPayloadParam));
        final fromBase64 = parseJson(decodedBase64);
        if (fromBase64 != null) {
          return fromBase64;
        }
      } catch (e, st) {
        logAppError('MacroLabProfileSyncService.parseDeepLinkBase64', e, st);
      }
    }

    final weight = _parsePositiveDouble(
      params['weight'] ?? params['bodyWeightKg'] ?? params['weightKg'],
      min: 25,
      max: 350,
    );
    final height = _parsePositiveDouble(
      params['height'] ?? params['heightCm'],
      min: 100,
      max: 250,
    );
    final bodyFat = _parsePositiveDouble(
      params['bf'] ?? params['bodyFatPercent'] ?? params['bodyFat'],
      min: 3,
      max: 65,
    );
    final goal = TrainingGoal.fromStorage(
      params['goal'] ?? params['trainingGoal'],
    );
    final muscleLevel = MuscleLevel.fromStorage(
      params['muscle_level'] ?? params['muscleLevel'],
    );
    final updatedAt = _parseDateTime(
      params['updated_at'] ?? params['updatedAt'],
    );

    final payload = MacroLabProfilePayload(
      bodyWeightKg: weight,
      heightCm: height,
      bodyFatPercent: bodyFat,
      goal: goal,
      muscleLevel: muscleLevel,
      updatedAt: updatedAt,
    );

    return payload.hasAnyBiometricField ? payload : null;
  }

  /// Evalúa la fusión entre el perfil local actual y el payload entrante de MacroLab,
  /// indicando si los datos locales son más recientes para pedir confirmación.
  MacroLabImportPreview evaluateImport({
    required UserBodyProfile currentProfile,
    required MacroLabProfilePayload payload,
    DateTime? now,
  }) {
    final syncTime = now ?? DateTime.now();
    final localUpdatedAt = currentProfile.profileUpdatedAt;
    final incomingUpdatedAt = payload.updatedAt;

    final localIsNewer =
        localUpdatedAt != null &&
        incomingUpdatedAt != null &&
        localUpdatedAt.isAfter(incomingUpdatedAt);

    final effectiveUpdatedAt =
        incomingUpdatedAt != null &&
            (localUpdatedAt == null || incomingUpdatedAt.isAfter(localUpdatedAt))
        ? incomingUpdatedAt
        : syncTime;

    final merged = currentProfile.copyWith(
      bodyWeightKg: payload.bodyWeightKg,
      heightCm: payload.heightCm,
      bodyFatPercent: payload.bodyFatPercent,
      trainingGoal: payload.goal,
      muscleLevel: payload.muscleLevel,
      // Si MacroLab provee % de grasa exacto, limpia la auto-evaluación manual
      // para evitar ambigüedad en la UI.
      clearSelfAssessedBodyComp: payload.bodyFatPercent != null,
      macrolabSyncedAt: syncTime,
      profileUpdatedAt: effectiveUpdatedAt,
    );

    return MacroLabImportPreview(
      payload: payload,
      mergedProfile: merged,
      localIsNewer: localIsNewer,
    );
  }

  /// Consulta el enlace inicial `formlab://profile?...` si la app fue abierta desde MacroLab.
  Future<Uri?> getInitialDeepLink() async {
    try {
      final raw = await _deepLinkChannel.invokeMethod<String>('getInitialLink');
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      return Uri.tryParse(raw.trim());
    } on MissingPluginException {
      return null;
    } catch (e, st) {
      logAppError('MacroLabProfileSyncService.getInitialDeepLink', e, st);
      return null;
    }
  }

  /// Registra un listener para enlaces `formlab://profile?...` recibidos con la app abierta.
  void setDeepLinkHandler(void Function(Uri uri)? onUri) {
    if (onUri == null) {
      _deepLinkChannel.setMethodCallHandler(null);
      return;
    }
    _deepLinkChannel.setMethodCallHandler((call) async {
      if (call.method == 'onLink' && call.arguments is String) {
        final uri = Uri.tryParse((call.arguments as String).trim());
        if (uri != null) {
          onUri(uri);
        }
      }
    });
  }

  double? _parsePositiveDouble(
    Object? raw, {
    required double min,
    required double max,
  }) {
    if (raw == null) {
      return null;
    }
    final parsed = switch (raw) {
      num n => n.toDouble(),
      String s => double.tryParse(s.trim().replaceAll(',', '.')),
      _ => null,
    };
    if (parsed == null || parsed < min || parsed > max) {
      return null;
    }
    return double.parse(parsed.toStringAsFixed(1));
  }

  int? _parseInt(Object? raw) {
    if (raw is int) {
      return raw;
    }
    if (raw is num) {
      return raw.toInt();
    }
    if (raw is String) {
      return int.tryParse(raw.trim());
    }
    return null;
  }

  DateTime? _parseDateTime(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    return null;
  }
}
