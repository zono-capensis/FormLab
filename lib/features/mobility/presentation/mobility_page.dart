import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/mobility_repository.dart';
import '../data/mobility_seed.dart';
import '../domain/mobility_routine.dart';
import 'mobility_player_screen.dart';

/// Pestaña **Movilidad**: micro-rutinas posturales guiadas y recordatorio local.
class MobilityPage extends StatefulWidget {
  const MobilityPage({
    super.key,
    this.repository,
  });

  final MobilityRepository? repository;

  @override
  State<MobilityPage> createState() => _MobilityPageState();
}

class _MobilityPageState extends State<MobilityPage> {
  late final MobilityRepository _repository;

  MobilityCategory? _selectedCategory;
  List<MobilityRoutine> _routines = initialMobilitySeed;
  List<MobilityLog> _recentLogs = const <MobilityLog>[];
  MobilityReminderConfig _reminder = const MobilityReminderConfig(
    enabled: false,
    hour: 16,
    minute: 0,
  );
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MobilityRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait<Object>(<Future<Object>>[
      _repository.getRoutines(category: _selectedCategory),
      _repository.getRecentLogs(limit: 20),
      _repository.getReminderConfig(),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _routines = results[0] as List<MobilityRoutine>;
      _recentLogs = results[1] as List<MobilityLog>;
      _reminder = results[2] as MobilityReminderConfig;
      _isLoading = false;
    });
  }

  Future<void> _selectCategory(MobilityCategory? category) async {
    setState(() => _selectedCategory = category);
    final routines = await _repository.getRoutines(category: category);
    if (!mounted) {
      return;
    }
    setState(() => _routines = routines);
  }

  Future<void> _startRoutine(MobilityRoutine routine) async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MobilityPlayerScreen(
          routine: routine,
          repository: _repository,
        ),
      ),
    );
    if (completed == true) {
      await _loadData();
    }
  }

  Future<void> _toggleReminder(bool enabled) async {
    final updated = _reminder.copyWith(enabled: enabled);
    setState(() => _reminder = updated);
    await _repository.saveReminderConfig(updated);
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminder.hour, minute: _reminder.minute),
    );
    if (picked == null || !mounted) {
      return;
    }
    final updated = _reminder.copyWith(
      enabled: true,
      hour: picked.hour,
      minute: picked.minute,
    );
    setState(() => _reminder = updated);
    await _repository.saveReminderConfig(updated);
  }

  int get _logsLastSevenDays {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _recentLogs.where((log) => log.completedAt.isAfter(cutoff)).length;
  }

  static IconData _iconForCategory(MobilityCategory category) {
    return switch (category) {
      MobilityCategory.neckBack => Icons.airline_seat_recline_normal_rounded,
      MobilityCategory.hips => Icons.accessibility_new_rounded,
      MobilityCategory.wrists => Icons.pan_tool_alt_outlined,
      MobilityCategory.warmup => Icons.local_fire_department_outlined,
      MobilityCategory.cooldown => Icons.spa_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.mobilityEyebrow,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mobilityAccent,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.mobilityHeadline,
                    style: theme.textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            StatusPill(
              label: l10n.mobilityWeeklyBadge(_logsLastSevenDays),
              color: colors.mobilityAccent,
              icon: Icons.check_circle_outline_rounded,
            ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.notifications_active_outlined,
                color: colors.mobilityAccent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: _pickReminderTime,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.mobilityReminderCardTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        _reminder.enabled
                            ? l10n.mobilityReminderScheduled(
                                _reminder.formattedTime,
                              )
                            : l10n.mobilityReminderOptional(
                                _reminder.formattedTime,
                              ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Switch(
                value: _reminder.enabled,
                onChanged: _toggleReminder,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              FilterChip(
                label: Text(l10n.commonAllFem),
                selected: _selectedCategory == null,
                onSelected: (_) => _selectCategory(null),
              ),
              for (final category in MobilityCategory.values) ...<Widget>[
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(category.localizedLabel(l10n)),
                  selected: _selectedCategory == category,
                  onSelected: (selected) =>
                      _selectCategory(selected ? category : null),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_routines.isEmpty)
          SectionCard(
            child: Text(
              l10n.mobilityEmptyCategory,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (var i = 0; i < _routines.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            _MobilityRoutineCard(
              routine: _routines[i],
              icon: _iconForCategory(_routines[i].category),
              accentColor: colors.mobilityAccent,
              onStart: () => _startRoutine(_routines[i]),
            ),
          ],
      ],
    );
  }
}

class _MobilityRoutineCard extends StatelessWidget {
  const _MobilityRoutineCard({
    required this.routine,
    required this.icon,
    required this.accentColor,
    required this.onStart,
  });

  final MobilityRoutine routine;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(routine.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StatusPill(
                          label: routine.category.localizedLabel(l10n),
                          color: accentColor,
                        ),
                        StatusPill(
                          label: l10n.commonMinCount(routine.estimatedMinutes),
                          color: colorScheme.primary,
                          icon: Icons.schedule_rounded,
                        ),
                        StatusPill(
                          label: l10n.commonStepsCount(routine.steps.length),
                          color: colorScheme.secondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            routine.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(l10n.mobilityStartGuidedBtn),
            ),
          ),
        ],
      ),
    );
  }
}
