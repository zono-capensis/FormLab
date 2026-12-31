import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/mobility/presentation/mobility_page.dart';
import '../../features/progress/presentation/progress_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/workout/data/workout_session_repository.dart';
import '../../features/workout/presentation/active_workout_screen.dart';
import '../../features/workout/presentation/workout_page.dart';
import '../ecosystem/macrolab_profile_sync_service.dart';
import '../l10n/l10n_extensions.dart';
import '../l10n/locale_controller.dart';
import '../profile/body_composition_ui_helper.dart';
import '../profile/user_profile_repository.dart';
import '../theme/theme_controller.dart';
import '../widget/home_widget_sync_service.dart';

/// Contenedor principal con AppBar, Drawer, IndexedStack y NavigationBar de 5 pestañas:
/// Hoy, Entreno, Movilidad, Progreso y Ajustes.
class MainShell extends StatefulWidget {
  MainShell({
    super.key,
    ThemeController? themeController,
    LocaleController? localeController,
    this.profileSyncService,
    this.userProfileRepository,
    this.sessionRepository,
  }) : themeController = themeController ?? ThemeController(),
       localeController = localeController ?? LocaleController();

  final ThemeController themeController;
  final LocaleController localeController;
  final MacroLabProfileSyncService? profileSyncService;
  final UserProfileRepository? userProfileRepository;
  final WorkoutSessionRepository? sessionRepository;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const int _workoutTabIndex = 1;
  static const int _settingsTabIndex = 4;

  late final MacroLabProfileSyncService _profileSyncService;
  late final UserProfileRepository _userProfileRepository;
  late final WorkoutSessionRepository _sessionRepository;
  StreamSubscription<Uri?>? _homeWidgetClickSubscription;
  int _selectedIndex = 0;
  SettingsSection _settingsSection = SettingsSection.all;
  int _profileSyncGeneration = 0;

  @override
  void initState() {
    super.initState();
    _profileSyncService =
        widget.profileSyncService ?? MacroLabProfileSyncService();
    _userProfileRepository =
        widget.userProfileRepository ?? UserProfileRepository();
    _sessionRepository = widget.sessionRepository ?? WorkoutSessionRepository();
    _initIncomingDeepLinks();
    _initHomeWidgetLaunchListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUnfinishedWorkoutDraft();
    });
  }

  Future<void> _initHomeWidgetLaunchListener() async {
    try {
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (mounted && HomeWidgetSyncService.isWorkoutLaunchUri(initialUri)) {
        setState(() => _selectedIndex = _workoutTabIndex);
      }
      _homeWidgetClickSubscription = HomeWidget.widgetClicked.listen((uri) {
        if (mounted && HomeWidgetSyncService.isWorkoutLaunchUri(uri)) {
          setState(() => _selectedIndex = _workoutTabIndex);
        }
      });
    } catch (_) {
      // Ignora en entornos sin plugin nativo (ej. pruebas de widget / desktop).
    }
  }

  Future<void> _checkUnfinishedWorkoutDraft() async {
    final draft = await _sessionRepository.getActiveDraft();
    if (draft == null || !mounted) {
      return;
    }
    final l10n = context.l10n;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.workoutDraftTitle),
          content: Text(
            l10n.workoutDraftSubtitle(
              draft.routineDayName,
              draft.completedSetsCount,
              draft.entries.length,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('later'),
              child: Text(l10n.workoutDraftLaterBtn),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('discard'),
              child: Text(l10n.workoutDraftDiscardBtn),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop('resume'),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(l10n.workoutDraftResumeBtn),
            ),
          ],
        );
      },
    );
    if (!mounted) {
      return;
    }
    if (action == 'discard') {
      await _sessionRepository.clearActiveDraft();
      if (mounted) {
        setState(() => _profileSyncGeneration += 1);
      }
    } else if (action == 'resume') {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ActiveWorkoutScreen(
            initialDraft: draft,
            sessionRepository: _sessionRepository,
            userProfileRepository: _userProfileRepository,
          ),
        ),
      );
      if (mounted) {
        setState(() => _profileSyncGeneration += 1);
      }
    }
  }

  @override
  void dispose() {
    _homeWidgetClickSubscription?.cancel();
    _profileSyncService.setDeepLinkHandler(null);
    super.dispose();
  }

  Future<void> _initIncomingDeepLinks() async {
    _profileSyncService.setDeepLinkHandler((uri) {
      _handleIncomingDeepLink(uri);
    });
    final initial = await _profileSyncService.getInitialDeepLink();
    if (initial != null && mounted) {
      await _handleIncomingDeepLink(initial);
    }
  }

  Future<void> _handleIncomingDeepLink(Uri uri) async {
    final payload = _profileSyncService.parseDeepLink(uri);
    if (payload == null || !mounted) {
      return;
    }
    final current = await _userProfileRepository.getProfile();
    if (!mounted) {
      return;
    }
    final merged = await BodyCompositionUiHelper.confirmAndMergePayload(
      context,
      currentProfile: current,
      payload: payload,
      syncService: _profileSyncService,
      alwaysConfirm: true,
    );
    if (merged == null || !mounted) {
      return;
    }
    await _userProfileRepository.saveProfile(merged);
    if (!mounted) {
      return;
    }
    setState(() {
      _profileSyncGeneration += 1;
      _settingsSection = SettingsSection.profile;
      _selectedIndex = _settingsTabIndex;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.macrolabImportSuccessMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openSettingsFromDrawer(SettingsSection section) {
    Navigator.of(context).pop();
    setState(() {
      _settingsSection = section;
      _selectedIndex = _settingsTabIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final destinations = <_ShellDestination>[
      _ShellDestination(
        label: l10n.navToday,
        icon: Icons.today_outlined,
        selectedIcon: Icons.today_rounded,
      ),
      _ShellDestination(
        label: l10n.navWorkout,
        icon: Icons.fitness_center_outlined,
        selectedIcon: Icons.fitness_center_rounded,
      ),
      _ShellDestination(
        label: l10n.navMobility,
        icon: Icons.self_improvement_outlined,
        selectedIcon: Icons.self_improvement_rounded,
      ),
      _ShellDestination(
        label: l10n.navProgress,
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights_rounded,
      ),
      _ShellDestination(
        label: l10n.navSettings,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
    ];

    final currentDestination = destinations[_selectedIndex];

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.fitness_center_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'FormLab',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l10n.drawerSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text(
                  l10n.drawerSettingsHeader.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(l10n.settingsCategoryAppearance),
                onTap: () =>
                    _openSettingsFromDrawer(SettingsSection.appearance),
              ),
              ListTile(
                leading: const Icon(Icons.health_and_safety_outlined),
                title: Text(l10n.settingsCategoryProfile),
                onTap: () => _openSettingsFromDrawer(SettingsSection.profile),
              ),
              ListTile(
                leading: const Icon(Icons.event_repeat_outlined),
                title: Text(l10n.settingsCategoryTraining),
                onTap: () => _openSettingsFromDrawer(SettingsSection.training),
              ),
              ListTile(
                leading: const Icon(Icons.watch_outlined),
                title: Text(l10n.settingsCategoryIntegrations),
                onTap: () =>
                    _openSettingsFromDrawer(SettingsSection.integrations),
              ),
              const Divider(height: 16),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(l10n.settingsTitle),
                onTap: () => _openSettingsFromDrawer(SettingsSection.all),
              ),
            ],
          ),
        ),
      ),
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
            Text(currentDestination.label),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: <Widget>[
          const TodayPage(),
          WorkoutPage(
            key: ValueKey<int>(_profileSyncGeneration),
            sessionRepository: widget.sessionRepository,
          ),
          const MobilityPage(),
          ProgressPage(
            key: ValueKey<int>(_profileSyncGeneration),
            onOpenAiSettings: () {
              setState(() {
                _settingsSection = SettingsSection.integrations;
                _selectedIndex = _settingsTabIndex;
              });
            },
          ),
          SettingsPage(
            themeController: widget.themeController,
            localeController: widget.localeController,
            initialSection: _settingsSection,
            embedded: true,
            onProfileUpdated: () {
              setState(() => _profileSyncGeneration += 1);
            },
          ),
        ],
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
          destinations: destinations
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
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
