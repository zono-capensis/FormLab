import 'package:health/health.dart';

import '../logging/app_logger.dart';

/// Biométricos recientes leídos desde Android Health Connect para pre-llenar Readiness.
class HealthConnectBiometrics {
  const HealthConnectBiometrics({
    this.sleepHours,
    this.deepSleepMinutes,
    this.remSleepMinutes,
    this.restingHeartRateBpm,
    this.hrvRmssdMs,
    required this.syncedAt,
  });

  final double? sleepHours;
  final int? deepSleepMinutes;
  final int? remSleepMinutes;
  final double? restingHeartRateBpm;
  final double? hrvRmssdMs;
  final DateTime syncedAt;

  bool get hasUsefulData =>
      (sleepHours != null && sleepHours! > 0) ||
      restingHeartRateBpm != null ||
      hrvRmssdMs != null;

  /// Calidad estimada del sueño (1–5) combinando duración total y sueño profundo/REM.
  int get inferredSleepQuality {
    final hours = sleepHours;
    if (hours == null || hours <= 0) {
      return 3;
    }
    var quality = hours >= 7.5
        ? 4
        : hours >= 6.5
            ? 3
            : hours >= 5.5
                ? 2
                : 1;
    final restorativeMins = (deepSleepMinutes ?? 0) + (remSleepMinutes ?? 0);
    if (restorativeMins >= 150 && quality < 5) {
      quality += 1;
    }
    return quality.clamp(1, 5);
  }
}

/// Estado de la solicitud de sincronización con Health Connect.
enum HealthConnectSyncStatus {
  synced,
  unavailable,
  permissionDenied,
  noRecentData,
}

class HealthConnectSyncResult {
  const HealthConnectSyncResult({
    required this.status,
    this.biometrics,
  });

  final HealthConnectSyncStatus status;
  final HealthConnectBiometrics? biometrics;

  bool get isSynced =>
      status == HealthConnectSyncStatus.synced && biometrics != null;
}

typedef HealthBiometricsFetcher = Future<HealthConnectSyncResult> Function({
  required bool requestPermissions,
  required DateTime now,
});

/// Servicio de lectura real desde Android Health Connect (`health` package).
///
/// Lee horas y fases de sueño (última noche), frecuencia cardíaca en reposo (RHR)
/// y variabilidad de frecuencia cardíaca (HRV / RMSSD) únicamente con permiso
/// explícito del usuario, degradando de forma segura al check-in manual si no
/// está instalado o si se niegan permisos.
class HealthConnectReadinessService {
  HealthConnectReadinessService({
    HealthBiometricsFetcher? fetcher,
  }) : _fetcher = fetcher ?? _defaultHealthConnectFetcher;

  final HealthBiometricsFetcher _fetcher;

  static const List<HealthDataType> _readTypes = <HealthDataType>[
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
  ];

  /// Lee los biométricos recientes de Health Connect.
  ///
  /// Si [requestPermissions] es `true`, solicita permiso explícito al usuario.
  /// Nunca lanza excepciones no controladas hacia la UI.
  Future<HealthConnectSyncResult> fetchLatestBiometrics({
    bool requestPermissions = false,
    DateTime? now,
  }) async {
    try {
      return await _fetcher(
        requestPermissions: requestPermissions,
        now: now ?? DateTime.now(),
      );
    } catch (e, st) {
      logAppError('HealthConnectReadinessService.fetchLatestBiometrics', e, st);
      return const HealthConnectSyncResult(
        status: HealthConnectSyncStatus.unavailable,
      );
    }
  }

  static Future<HealthConnectSyncResult> _defaultHealthConnectFetcher({
    required bool requestPermissions,
    required DateTime now,
  }) async {
    final health = Health();
    await health.configure();

    final available = await health.isHealthConnectAvailable();
    if (!available) {
      return const HealthConnectSyncResult(
        status: HealthConnectSyncStatus.unavailable,
      );
    }

    final permissions = List<HealthDataAccess>.filled(
      _readTypes.length,
      HealthDataAccess.READ,
    );

    bool authorized;
    if (requestPermissions) {
      authorized = await health.requestAuthorization(
        _readTypes,
        permissions: permissions,
      );
    } else {
      authorized = (await health.hasPermissions(
            _readTypes,
            permissions: permissions,
          )) ??
          false;
    }

    if (!authorized) {
      return const HealthConnectSyncResult(
        status: HealthConnectSyncStatus.permissionDenied,
      );
    }

    final startTime = now.subtract(const Duration(hours: 24));
    final points = await health.getHealthDataFromTypes(
      types: _readTypes,
      startTime: startTime,
      endTime: now,
    );

    if (points.isEmpty) {
      return const HealthConnectSyncResult(
        status: HealthConnectSyncStatus.noRecentData,
      );
    }

    var asleepMinutes = 0.0;
    var deepMinutes = 0.0;
    var remMinutes = 0.0;
    double? latestRhr;
    DateTime? latestRhrAt;
    double? latestHrv;
    DateTime? latestHrvAt;

    for (final point in points) {
      final durationMinutes =
          point.dateTo.difference(point.dateFrom).inMinutes.toDouble();
      final numeric = point.value is NumericHealthValue
          ? (point.value as NumericHealthValue).numericValue.toDouble()
          : null;

      switch (point.type) {
        case HealthDataType.SLEEP_ASLEEP:
          asleepMinutes += durationMinutes > 0 ? durationMinutes : (numeric ?? 0);
        case HealthDataType.SLEEP_DEEP:
          deepMinutes += durationMinutes > 0 ? durationMinutes : (numeric ?? 0);
        case HealthDataType.SLEEP_REM:
          remMinutes += durationMinutes > 0 ? durationMinutes : (numeric ?? 0);
        case HealthDataType.RESTING_HEART_RATE:
          if (numeric != null &&
              (latestRhrAt == null || point.dateTo.isAfter(latestRhrAt))) {
            latestRhr = numeric;
            latestRhrAt = point.dateTo;
          }
        case HealthDataType.HEART_RATE_VARIABILITY_RMSSD:
          if (numeric != null &&
              (latestHrvAt == null || point.dateTo.isAfter(latestHrvAt))) {
            latestHrv = numeric;
            latestHrvAt = point.dateTo;
          }
        default:
          break;
      }
    }

    final totalSleepMinutes =
        asleepMinutes > 0 ? asleepMinutes : (deepMinutes + remMinutes);
    final sleepHours = totalSleepMinutes > 0
        ? double.parse((totalSleepMinutes / 60.0).toStringAsFixed(1))
        : null;

    final biometrics = HealthConnectBiometrics(
      sleepHours: sleepHours,
      deepSleepMinutes: deepMinutes > 0 ? deepMinutes.round() : null,
      remSleepMinutes: remMinutes > 0 ? remMinutes.round() : null,
      restingHeartRateBpm: latestRhr,
      hrvRmssdMs: latestHrv,
      syncedAt: now,
    );

    if (!biometrics.hasUsefulData) {
      return const HealthConnectSyncResult(
        status: HealthConnectSyncStatus.noRecentData,
      );
    }

    return HealthConnectSyncResult(
      status: HealthConnectSyncStatus.synced,
      biometrics: biometrics,
    );
  }
}
