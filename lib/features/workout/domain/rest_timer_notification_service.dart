import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/logging/app_logger.dart';

/// Servicio ligero para programar, reprogramar o cancelar notificaciones locales
/// de fin de descanso cuando la app pasa a segundo plano.
class RestTimerNotificationService {
  RestTimerNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.enabled = true,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int restFinishedNotificationId = 41001;
  static const String _channelId = 'formlab_rest_timer';
  static const String _channelName = 'Rest Timer';
  static const String _channelDescription =
      'Alerts when a workout rest interval completes.';

  final FlutterLocalNotificationsPlugin _plugin;
  final bool enabled;

  bool _initialized = false;
  bool _permissionRequested = false;

  Future<bool> _ensureInitialized({bool requestPermission = false}) async {
    if (!enabled) {
      return false;
    }
    try {
      if (!_initialized) {
        tz_data.initializeTimeZones();
        const androidInit = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );
        const initSettings = InitializationSettings(android: androidInit);
        await _plugin.initialize(initSettings);
        _initialized = true;
      }

      if (requestPermission && !_permissionRequested) {
        _permissionRequested = true;
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
      }
      return true;
    } catch (e, st) {
      logAppError('RestTimerNotificationService._ensureInitialized', e, st);
      return false;
    }
  }

  /// Solicita permiso explícito de notificaciones (Android 13+) al activar el interruptor.
  Future<void> requestPermissionIfNeeded() async {
    await _ensureInitialized(requestPermission: true);
  }

  /// Programa (o reprograma) una notificación para el instante [endAt].
  Future<void> scheduleRestFinished({
    required DateTime endAt,
    required String title,
    required String body,
  }) async {
    if (!enabled) {
      return;
    }
    if (!endAt.isAfter(DateTime.now())) {
      await cancelRestNotification();
      return;
    }

    final ready = await _ensureInitialized(requestPermission: true);
    if (!ready) {
      return;
    }

    try {
      await _plugin.cancel(restFinishedNotificationId);
      final scheduledDate = tz.TZDateTime.from(endAt.toUtc(), tz.UTC);
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );
      const details = NotificationDetails(android: androidDetails);
      await _plugin.zonedSchedule(
        restFinishedNotificationId,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e, st) {
      logAppError('RestTimerNotificationService.scheduleRestFinished', e, st);
    }
  }

  /// Cancela la notificación programada cuando el usuario omite o finaliza antes.
  Future<void> cancelRestNotification() async {
    if (!enabled || !_initialized) {
      return;
    }
    try {
      await _plugin.cancel(restFinishedNotificationId);
    } catch (e, st) {
      logAppError('RestTimerNotificationService.cancelRestNotification', e, st);
    }
  }
}
