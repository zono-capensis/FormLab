import '../../../core/database/app_database.dart';
import '../../../core/database/models/daily_checkin.dart';
import '../../../core/logging/app_logger.dart';
import '../../mobility/domain/mobility_routine.dart';
import '../../workout/data/exercise_seed.dart';
import '../../workout/domain/cardio_session.dart';
import '../../workout/domain/exercise.dart';
import '../../workout/domain/mesocycle.dart';
import '../../workout/domain/routine.dart';
import '../../workout/domain/workout_session.dart';
import '../domain/progress_analytics_service.dart';

/// Repositorio agregador de datos locales para la pestaña Progreso.
class ProgressRepository {
  ProgressRepository({
    AppDatabase? database,
    this.analyticsService = const ProgressAnalyticsService(),
    this._inMemoryWorkouts,
    this._inMemoryCardio,
    this._inMemoryCheckins,
    this._inMemoryMobilityLogs,
    this._inMemoryCatalog,
    this._inMemoryRoutines,
    this._inMemoryActiveMesocycle,
  }) : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  final ProgressAnalyticsService analyticsService;
  final List<WorkoutSession>? _inMemoryWorkouts;
  final List<CardioSession>? _inMemoryCardio;
  final List<DailyCheckin>? _inMemoryCheckins;
  final List<MobilityLog>? _inMemoryMobilityLogs;
  final List<Exercise>? _inMemoryCatalog;
  final List<Routine>? _inMemoryRoutines;
  final Mesocycle? _inMemoryActiveMesocycle;

  Future<ProgressDataset> loadDataset() async {
    if (_inMemoryWorkouts != null ||
        _inMemoryCardio != null ||
        _inMemoryCheckins != null ||
        _inMemoryMobilityLogs != null ||
        _inMemoryCatalog != null ||
        _inMemoryRoutines != null ||
        _inMemoryActiveMesocycle != null) {
      return ProgressDataset(
        workoutSessions: _inMemoryWorkouts ?? const <WorkoutSession>[],
        cardioSessions: _inMemoryCardio ?? const <CardioSession>[],
        checkins: _inMemoryCheckins ?? const <DailyCheckin>[],
        mobilityLogs: _inMemoryMobilityLogs ?? const <MobilityLog>[],
        catalog: _inMemoryCatalog ?? initialExerciseSeed,
        routines: _inMemoryRoutines ?? const <Routine>[],
        activeMesocycle: _inMemoryActiveMesocycle,
      );
    }

    try {
      final results = await Future.wait<Object?>(<Future<Object?>>[
        _database.getRecentWorkoutSessions(limit: 500),
        _database.getRecentCardioSessions(limit: 500),
        _database.getRecentCheckins(limit: 365),
        _database.getRecentMobilityLogs(limit: 500),
        _database.getExercises(),
        _database.getRoutines(),
        _database.getActiveMesocycle(),
      ]);
      return ProgressDataset(
        workoutSessions: results[0]! as List<WorkoutSession>,
        cardioSessions: results[1]! as List<CardioSession>,
        checkins: results[2]! as List<DailyCheckin>,
        mobilityLogs: results[3]! as List<MobilityLog>,
        catalog: results[4]! as List<Exercise>,
        routines: results[5]! as List<Routine>,
        activeMesocycle: results[6] as Mesocycle?,
      );
    } catch (e, st) {
      logAppError('ProgressRepository.loadDataset', e, st);
      return const ProgressDataset(
        workoutSessions: <WorkoutSession>[],
        cardioSessions: <CardioSession>[],
        checkins: <DailyCheckin>[],
        mobilityLogs: <MobilityLog>[],
        catalog: initialExerciseSeed,
      );
    }
  }
}

/// Conjunto completo de registros locales cargado una vez por recarga de Progreso.
class ProgressDataset {
  const ProgressDataset({
    required this.workoutSessions,
    required this.cardioSessions,
    required this.checkins,
    required this.mobilityLogs,
    required this.catalog,
    this.routines = const <Routine>[],
    this.activeMesocycle,
  });

  final List<WorkoutSession> workoutSessions;
  final List<CardioSession> cardioSessions;
  final List<DailyCheckin> checkins;
  final List<MobilityLog> mobilityLogs;
  final List<Exercise> catalog;
  final List<Routine> routines;
  final Mesocycle? activeMesocycle;
}
