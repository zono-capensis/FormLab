import 'package:material_ui/material_ui.dart';

import '../../features/mobility/domain/mobility_routine.dart';
import '../../features/mobility/presentation/mobility_player_screen.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/workout/domain/exercise.dart';
import '../../features/workout/domain/routine.dart';
import '../../features/workout/presentation/active_workout_screen.dart';
import '../../features/workout/presentation/cardio_page.dart';
import '../../features/workout/presentation/exercise_catalog_page.dart';
import '../../features/workout/presentation/routine_builder_page.dart';
import '../../features/workout/presentation/routine_detail_page.dart';
import '../../features/workout/presentation/routine_generator_page.dart';
import '../l10n/locale_controller.dart';
import '../theme/theme_controller.dart';
import 'main_shell.dart';

/// Definición centralizada de rutas de navegación de FormLab.
abstract final class AppRoutes {
  static const String home = '/';
  static const String settings = '/settings';
  static const String exerciseCatalog = '/workout/catalog';
  static const String routineGenerator = '/workout/generator';
  static const String routineBuilder = '/workout/builder';
  static const String routineDetail = '/workout/detail';
  static const String activeWorkout = '/workout/active';
  static const String cardio = '/workout/cardio';
  static const String mobilityPlayer = '/mobility/player';

  static Route<dynamic> onGenerateRoute(
    RouteSettings routeSettings, {
    required ThemeController themeController,
    required LocaleController localeController,
  }) {
    switch (routeSettings.name) {
      case settings:
        final initialSection = routeSettings.arguments is SettingsSection
            ? routeSettings.arguments! as SettingsSection
            : SettingsSection.all;
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => SettingsPage(
            themeController: themeController,
            localeController: localeController,
            initialSection: initialSection,
          ),
        );
      case exerciseCatalog:
        final initialMuscle = routeSettings.arguments is MuscleGroup
            ? routeSettings.arguments! as MuscleGroup
            : null;
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => ExerciseCatalogPage(initialMuscle: initialMuscle),
        );
      case routineGenerator:
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => const RoutineGeneratorPage(),
        );
      case routineBuilder:
        final initialRoutine = routeSettings.arguments is Routine
            ? routeSettings.arguments! as Routine
            : null;
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => RoutineBuilderPage(initialRoutine: initialRoutine),
        );
      case routineDetail:
        final routine = routeSettings.arguments! as Routine;
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => RoutineDetailPage(routine: routine),
        );
      case activeWorkout:
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => const ActiveWorkoutScreen(),
        );
      case cardio:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => const CardioPage(),
        );
      case mobilityPlayer:
        final routine = routeSettings.arguments! as MobilityRoutine;
        return MaterialPageRoute<bool>(
          settings: routeSettings,
          builder: (_) => MobilityPlayerScreen(routine: routine),
        );
      case home:
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => MainShell(
            themeController: themeController,
            localeController: localeController,
          ),
        );
    }
  }
}
