import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/mobility/domain/mobility_routine.dart';
import '../../features/progress/domain/progress_analytics_service.dart';
import '../../features/workout/domain/cardio_session.dart';
import '../../features/workout/domain/mesocycle.dart';
import '../../features/workout/domain/routine.dart';
import '../../features/workout/domain/workout_session.dart';
import '../database/app_database.dart';
import '../database/models/daily_checkin.dart';
import '../l10n/locale_controller.dart';
import '../logging/app_logger.dart';

/// Abstracción del puente nativo `home_widget` (inyectable en pruebas unitarias).
abstract class HomeWidgetBridge {
  Future<void> saveString(String key, String value);
  Future<void> updateAndroidWidget({
    required String providerName,
    required String qualifiedProviderName,
  });
}

class _FlutterHomeWidgetBridge implements HomeWidgetBridge {
  const _FlutterHomeWidgetBridge();

  @override
  Future<void> saveString(String key, String value) async {
    await HomeWidget.saveWidgetData<String>(key, value);
  }

  @override
  Future<void> updateAndroidWidget({
    required String providerName,
    required String qualifiedProviderName,
  }) async {
    await HomeWidget.updateWidget(
      androidName: providerName,
      qualifiedAndroidName: qualifiedProviderName,
    );
  }
}

/// Instantánea formateada y localizada (ES/EN) lista para pintar en el widget nativo.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.todayRoutineTitle,
    required this.mesocycleLabel,
    required this.weeklyProgressLabel,
    required this.streakLabel,
    required this.statusLabel,
    required this.ctaLabel,
    required this.isRestDay,
    required this.completedThisWeek,
    required this.streakDays,
    required this.languageCode,
    required this.updatedAt,
    this.plannedThisWeek,
  });

  static const String keyTitle = 'formlab_widget_title';
  static const String keyMesocycle = 'formlab_widget_mesocycle';
  static const String keyWeeklyProgress = 'formlab_widget_weekly_progress';
  static const String keyStreak = 'formlab_widget_streak';
  static const String keyStatus = 'formlab_widget_status';
  static const String keyCta = 'formlab_widget_cta';
  static const String keyIsRest = 'formlab_widget_is_rest';
  static const String keyUpdatedAt = 'formlab_widget_updated_at';

  final String todayRoutineTitle;
  final String mesocycleLabel;
  final String weeklyProgressLabel;
  final String streakLabel;
  final String statusLabel;
  final String ctaLabel;
  final bool isRestDay;
  final int completedThisWeek;
  final int? plannedThisWeek;
  final int streakDays;
  final String languageCode;
  final DateTime updatedAt;

  Map<String, String> toKeyValueMap() => <String, String>{
    keyTitle: todayRoutineTitle,
    keyMesocycle: mesocycleLabel,
    keyWeeklyProgress: weeklyProgressLabel,
    keyStreak: streakLabel,
    keyStatus: statusLabel,
    keyCta: ctaLabel,
    keyIsRest: isRestDay ? 'true' : 'false',
    keyUpdatedAt: updatedAt.toIso8601String(),
  };
}

/// Servicio encargado de sincronizar el estado actual de FormLab (rutina de hoy,
/// mesociclo activo, sesiones semanales y racha) con el widget de pantalla de inicio.
class HomeWidgetSyncService {
  HomeWidgetSyncService({
    HomeWidgetBridge? bridge,
    this.analyticsService = const ProgressAnalyticsService(),
  }) : _bridge = bridge ?? const _FlutterHomeWidgetBridge();

  static final HomeWidgetSyncService instance = HomeWidgetSyncService();

  static const String androidProviderName = 'FormLabHomeWidgetProvider';
  static const String qualifiedAndroidProviderName =
      'com.zonocapensis.formlab.FormLabHomeWidgetProvider';
  static const String launchWorkoutUri = 'formlab://workout';

  final HomeWidgetBridge _bridge;
  final ProgressAnalyticsService analyticsService;

  /// Identifica si una URI recibida desde `home_widget` solicita abrir la pestaña Entreno.
  static bool isWorkoutLaunchUri(Uri? uri) {
    if (uri == null) {
      return false;
    }
    return uri.scheme.toLowerCase() == 'formlab' &&
        uri.host.toLowerCase() == 'workout';
  }

  /// Formatea localmente el estado del widget sin depender de canales de plataforma.
  HomeWidgetSnapshot buildSnapshot({
    required List<Routine> routines,
    required List<WorkoutSession> workoutSessions,
    List<CardioSession> cardioSessions = const <CardioSession>[],
    List<DailyCheckin> checkins = const <DailyCheckin>[],
    List<MobilityLog> mobilityLogs = const <MobilityLog>[],
    Mesocycle? activeMesocycle,
    String languageCode = 'es',
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final isEnglish = languageCode.toLowerCase().startsWith('en');
    final lang = isEnglish ? 'en' : 'es';

    final startOfToday = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );
    // Inicio de la semana calendario (lunes 00:00).
    final startOfWeek = startOfToday.subtract(
      Duration(days: referenceNow.weekday - DateTime.monday),
    );

    final weeklyWorkouts = workoutSessions
        .where(
          (s) =>
              !s.endedAt.isBefore(startOfWeek) &&
              !s.endedAt.isAfter(referenceNow),
        )
        .toList(growable: false);

    final trainedToday = weeklyWorkouts.any(
      (s) => !s.endedAt.isBefore(startOfToday),
    );

    final completedThisWeek = weeklyWorkouts.length;
    final primaryRoutine = routines.isNotEmpty ? routines.first : null;
    final plannedThisWeek =
        primaryRoutine != null && primaryRoutine.daysPerWeek > 0
        ? primaryRoutine.daysPerWeek
        : null;

    final streakDays = analyticsService.computeCurrentStreakDays(
      workoutSessions: workoutSessions,
      cardioSessions: cardioSessions,
      checkins: checkins,
      mobilityLogs: mobilityLogs,
      now: referenceNow,
    );

    final weeklyGoalMet =
        plannedThisWeek != null && completedThisWeek >= plannedThisWeek;
    final isRestDay = trainedToday || weeklyGoalMet || primaryRoutine == null;

    final todayRoutineTitle = _resolveTodayTitle(
      primaryRoutine: primaryRoutine,
      workoutSessions: workoutSessions,
      completedThisWeek: completedThisWeek,
      isRestDay: isRestDay,
      isEnglish: isEnglish,
    );

    final activeMeso = activeMesocycle != null && activeMesocycle.isActive
        ? activeMesocycle
        : null;

    final mesocycleLabel = _resolveMesocycleLabel(
      activeMesocycle: activeMeso,
      primaryRoutine: primaryRoutine,
      isEnglish: isEnglish,
    );

    final weeklyProgressLabel = plannedThisWeek != null
        ? '$completedThisWeek / $plannedThisWeek'
        : (isEnglish ? '$completedThisWeek sess.' : '$completedThisWeek ses.');

    final streakLabel = isEnglish
        ? '${streakDays}d streak'
        : 'Racha ${streakDays}d';

    final statusLabel = _resolveStatusLabel(
      trainedToday: trainedToday,
      weeklyGoalMet: weeklyGoalMet,
      isDeloadWeek: activeMeso?.isDeloadWeek ?? false,
      hasRoutine: primaryRoutine != null,
      isEnglish: isEnglish,
    );

    final ctaLabel = isRestDay
        ? (isEnglish ? 'Open' : 'Abrir')
        : (isEnglish ? 'Train' : 'Entrenar');

    return HomeWidgetSnapshot(
      todayRoutineTitle: todayRoutineTitle,
      mesocycleLabel: mesocycleLabel,
      weeklyProgressLabel: weeklyProgressLabel,
      streakLabel: streakLabel,
      statusLabel: statusLabel,
      ctaLabel: ctaLabel,
      isRestDay: isRestDay,
      completedThisWeek: completedThisWeek,
      plannedThisWeek: plannedThisWeek,
      streakDays: streakDays,
      languageCode: lang,
      updatedAt: referenceNow,
    );
  }

  /// Persiste [snapshot] en el almacenamiento compartido y solicita refresco nativo.
  Future<void> pushSnapshot(HomeWidgetSnapshot snapshot) async {
    try {
      final map = snapshot.toKeyValueMap();
      for (final entry in map.entries) {
        await _bridge.saveString(entry.key, entry.value);
      }
      await _bridge.updateAndroidWidget(
        providerName: androidProviderName,
        qualifiedProviderName: qualifiedAndroidProviderName,
      );
    } on MissingPluginException {
      // Entorno sin plugin nativo (ej. pruebas unitarias/desktop): ignorar sin fallar.
    } catch (e, st) {
      logAppError('HomeWidgetSyncService.pushSnapshot', e, st);
    }
  }

  /// Lee el estado actual desde SQLite y actualiza el widget de pantalla de inicio.
  Future<HomeWidgetSnapshot?> syncFromLocalData({
    AppDatabase? database,
    String? languageCode,
    DateTime? now,
  }) async {
    try {
      final db = database ?? AppDatabase.instance;
      final resolvedLang = languageCode ?? await _resolveSavedLanguageCode();

      final results = await Future.wait<Object?>(<Future<Object?>>[
        db.getRoutines(),
        db.getRecentWorkoutSessions(limit: 60),
        db.getRecentCardioSessions(limit: 60),
        db.getRecentCheckins(limit: 60),
        db.getRecentMobilityLogs(limit: 60),
        db.getActiveMesocycle(),
      ]);

      final snapshot = buildSnapshot(
        routines: results[0]! as List<Routine>,
        workoutSessions: results[1]! as List<WorkoutSession>,
        cardioSessions: results[2]! as List<CardioSession>,
        checkins: results[3]! as List<DailyCheckin>,
        mobilityLogs: results[4]! as List<MobilityLog>,
        activeMesocycle: results[5] as Mesocycle?,
        languageCode: resolvedLang,
        now: now,
      );

      await pushSnapshot(snapshot);
      return snapshot;
    } catch (e, st) {
      logAppError('HomeWidgetSyncService.syncFromLocalData', e, st);
      return null;
    }
  }

  Future<String> _resolveSavedLanguageCode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('formlab_app_locale');
      final option = AppLocaleOption.fromStorage(saved);
      final explicit = option.toLocale()?.languageCode;
      if (explicit != null) {
        return explicit;
      }
    } catch (_) {
      // Fallback al locale del sistema.
    }
    final systemLang = PlatformDispatcher.instance.locale.languageCode;
    return systemLang.toLowerCase().startsWith('en') ? 'en' : 'es';
  }

  String _resolveTodayTitle({
    required Routine? primaryRoutine,
    required List<WorkoutSession> workoutSessions,
    required int completedThisWeek,
    required bool isRestDay,
    required bool isEnglish,
  }) {
    if (isRestDay) {
      return isEnglish ? 'Rest day' : 'Día de descanso';
    }
    final routine = primaryRoutine!;
    if (routine.days.isEmpty) {
      return routine.name;
    }

    // Si hay historial previo que coincide con un día de esta rutina, avanza al siguiente.
    if (workoutSessions.isNotEmpty) {
      final lastName = workoutSessions.first.routineDayName
          .trim()
          .toLowerCase();
      final matchedIdx = routine.days.indexWhere(
        (d) => d.dayName.trim().toLowerCase() == lastName,
      );
      if (matchedIdx >= 0) {
        final nextDay = routine.days[(matchedIdx + 1) % routine.days.length];
        return nextDay.dayName;
      }
    }

    final nextDay = routine.days[completedThisWeek % routine.days.length];
    return nextDay.dayName;
  }

  String _resolveMesocycleLabel({
    required Mesocycle? activeMesocycle,
    required Routine? primaryRoutine,
    required bool isEnglish,
  }) {
    if (activeMesocycle != null) {
      return isEnglish
          ? 'Week ${activeMesocycle.currentWeek} of ${activeMesocycle.totalWeeks} · ${activeMesocycle.name}'
          : 'Semana ${activeMesocycle.currentWeek} de ${activeMesocycle.totalWeeks} · ${activeMesocycle.name}';
    }
    if (primaryRoutine != null) {
      return primaryRoutine.name;
    }
    return '';
  }

  String _resolveStatusLabel({
    required bool trainedToday,
    required bool weeklyGoalMet,
    required bool isDeloadWeek,
    required bool hasRoutine,
    required bool isEnglish,
  }) {
    if (trainedToday) {
      return isEnglish ? 'Done today' : 'Hecho hoy';
    }
    if (isDeloadWeek) {
      return isEnglish ? 'Deload week' : 'Descarga';
    }
    if (weeklyGoalMet) {
      return isEnglish ? 'Goal met' : 'Meta lograda';
    }
    if (!hasRoutine) {
      return isEnglish ? 'Rest day' : 'Descanso';
    }
    return isEnglish ? 'Ready' : 'Listo';
  }
}
