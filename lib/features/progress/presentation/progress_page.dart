import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../../workout/data/exercise_seed.dart';
import '../../workout/domain/exercise.dart';
import '../data/progress_repository.dart';
import '../domain/progress_analytics.dart';
import 'widgets/exercise_progression_chart.dart';
import 'widgets/muscle_distribution_card.dart';
import 'widgets/sleep_performance_card.dart';
import 'widgets/weekly_volume_chart.dart';

/// Pestaña **Progreso**: KPIs, volumen semanal, 1RM/PRs y sueño vs. rendimiento.
class ProgressPage extends StatefulWidget {
  const ProgressPage({
    super.key,
    this.repository,
    this.now,
  });

  final ProgressRepository? repository;
  final DateTime? now;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  late final ProgressRepository _repository;

  ProgressTimeRange _selectedRange = ProgressTimeRange.days30;
  ProgressDataset _dataset = const ProgressDataset(
    workoutSessions: <Never>[],
    cardioSessions: <Never>[],
    checkins: <Never>[],
    mobilityLogs: <Never>[],
    catalog: initialExerciseSeed,
  );
  Exercise? _selectedExercise;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ProgressRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    final dataset = await _repository.loadDataset();
    if (!mounted) {
      return;
    }

    final snapshot = _repository.analyticsService.buildSnapshot(
      range: _selectedRange,
      workoutSessions: dataset.workoutSessions,
      cardioSessions: dataset.cardioSessions,
      checkins: dataset.checkins,
      mobilityLogs: dataset.mobilityLogs,
      catalog: dataset.catalog,
      now: widget.now,
    );

    setState(() {
      _dataset = dataset;
      _selectedExercise ??= _pickInitialExercise(
        dataset.catalog,
        snapshot.exerciseHistoryCounts,
      );
      _isLoading = false;
    });
  }

  Exercise _pickInitialExercise(
    List<Exercise> catalog,
    Map<String, int> counts,
  ) {
    if (catalog.isEmpty) {
      return initialExerciseSeed.first;
    }
    Exercise best = catalog.first;
    var bestCount = counts[best.id] ?? 0;
    for (final ex in catalog) {
      final count = counts[ex.id] ?? 0;
      if (count > bestCount) {
        best = ex;
        bestCount = count;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    final snapshot = _repository.analyticsService.buildSnapshot(
      range: _selectedRange,
      workoutSessions: _dataset.workoutSessions,
      cardioSessions: _dataset.cardioSessions,
      checkins: _dataset.checkins,
      mobilityLogs: _dataset.mobilityLogs,
      catalog: _dataset.catalog,
      now: widget.now,
    );

    final activeExercise = _selectedExercise ??
        _pickInitialExercise(_dataset.catalog, snapshot.exerciseHistoryCounts);
    final exerciseReport = _repository.analyticsService.buildExerciseProgression(
      exercise: activeExercise,
      workoutSessions: _dataset.workoutSessions,
      range: _selectedRange,
      now: widget.now,
    );

    final summary = snapshot.summary;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'ANALÍTICAS',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Volumen, 1RM y recuperación',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Actualizar analíticas',
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ProgressTimeRange>(
              segments: ProgressTimeRange.values
                  .map(
                    (range) => ButtonSegment<ProgressTimeRange>(
                      value: range,
                      label: Text(range.label),
                    ),
                  )
                  .toList(growable: false),
              selected: <ProgressTimeRange>{_selectedRange},
              onSelectionChanged: (selection) {
                setState(() => _selectedRange = selection.first);
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _KpiTile(
                    icon: Icons.fitness_center_rounded,
                    accentColor: colorScheme.primary,
                    label: 'Entrenamientos',
                    value: '${summary.strengthSessions}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiTile(
                    icon: Icons.bar_chart_rounded,
                    accentColor: colorScheme.secondary,
                    label: 'Volumen total',
                    value:
                        '${WeeklyVolumeChartCard.formatCompactVolume(summary.totalVolumeKg)} kg',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _KpiTile(
                    icon: Icons.directions_run_rounded,
                    accentColor: colors.cardioAccent,
                    label: 'Cardio',
                    value: '${summary.cardioMinutes} min',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiTile(
                    icon: Icons.local_fire_department_outlined,
                    accentColor: colors.readinessGreen,
                    label: 'Racha actual',
                    value: '${summary.currentStreakDays} d',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ConsistencyStripCard(
              last7: snapshot.last7DaysSummary,
              last30: snapshot.last30DaysSummary,
            ),
            const SizedBox(height: 16),
            WeeklyVolumeChartCard(
              points: snapshot.weeklyVolume,
              rangeLabel: _selectedRange.label,
            ),
            const SizedBox(height: 16),
            MuscleDistributionCard(
              breakdown: snapshot.muscleBreakdown,
              rangeLabel: _selectedRange.label,
            ),
            const SizedBox(height: 16),
            ExerciseProgressionCard(
              catalog: snapshot.catalog,
              exerciseHistoryCounts: snapshot.exerciseHistoryCounts,
              selectedExercise: activeExercise,
              report: exerciseReport,
              onSelectExercise: (exercise) {
                setState(() => _selectedExercise = exercise);
              },
            ),
            const SizedBox(height: 16),
            SleepPerformanceCard(
              correlation: snapshot.sleepCorrelation,
            ),
          ],
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.accentColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color accentColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 19, color: accentColor),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyStripCard extends StatelessWidget {
  const _ConsistencyStripCard({
    required this.last7,
    required this.last30,
  });

  final ConsistencySummary last7;
  final ConsistencySummary last30;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Consistencia (7D / 30D)', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              StatusPill(
                label: 'Fuerza: ${last7.strengthSessions} / ${last30.strengthSessions}',
                color: colorScheme.primary,
              ),
              StatusPill(
                label: 'Cardio: ${last7.cardioMinutes}m / ${last30.cardioMinutes}m',
                color: colors.cardioAccent,
              ),
              StatusPill(
                label: 'Movilidad: ${last7.mobilityMinutes}m / ${last30.mobilityMinutes}m',
                color: colors.mobilityAccent,
              ),
              StatusPill(
                label: 'Check-ins: ${last7.checkinDays} / ${last30.checkinDays}',
                color: colors.readinessGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
