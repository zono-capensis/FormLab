import 'package:material_ui/material_ui.dart';

import '../../features/mobility/presentation/mobility_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/workout/presentation/workout_page.dart';
import 'app_routes.dart';

/// Contenedor principal con AppBar, IndexedStack y NavigationBar de 4 pestañas.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const List<_ShellDestination> _destinations = <_ShellDestination>[
    _ShellDestination(
      label: 'Hoy',
      appBarTitle: 'Hoy',
      icon: Icons.today_outlined,
      selectedIcon: Icons.today_rounded,
    ),
    _ShellDestination(
      label: 'Entreno',
      appBarTitle: 'Entreno',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center_rounded,
    ),
    _ShellDestination(
      label: 'Movilidad',
      appBarTitle: 'Movilidad',
      icon: Icons.self_improvement_outlined,
      selectedIcon: Icons.self_improvement_rounded,
    ),
    _ShellDestination(
      label: 'Progreso',
      appBarTitle: 'Progreso',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
  ];

  static const List<Widget> _pages = <Widget>[
    TodayPage(),
    WorkoutPage(),
    MobilityPage(),
    ProgressPage(),
  ];

  void _openSettings() {
    Navigator.of(context).pushNamed(AppRoutes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final currentDestination = _destinations[_selectedIndex];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Text(currentDestination.appBarTitle),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Ajustes',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            if (index != _selectedIndex) {
              setState(() {
                _selectedIndex = index;
              });
            }
          },
          destinations: _destinations
              .map(
                (destination) => NavigationDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: destination.label,
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination({
    required this.label,
    required this.appBarTitle,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String appBarTitle;
  final IconData icon;
  final IconData selectedIcon;
}
