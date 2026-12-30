import 'package:material_ui/material_ui.dart';

import '../../../../core/database/models/daily_checkin.dart';
import '../../../../core/ecosystem/health_connect_readiness_service.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/readiness_calculator_service.dart';

/// Modal rápido (~10 segundos) para registrar sueño, energía, estrés y molestias.
class CheckinModalSheet extends StatefulWidget {
  const CheckinModalSheet({
    super.key,
    this.initialCheckin,
    this.healthBiometrics,
    this.calculator = const ReadinessCalculatorService(),
    this.now,
  });

  final DailyCheckin? initialCheckin;
  final HealthConnectBiometrics? healthBiometrics;
  final ReadinessCalculatorService calculator;
  final DateTime? now;

  static Future<DailyCheckin?> show(
    BuildContext context, {
    DailyCheckin? initialCheckin,
    HealthConnectBiometrics? healthBiometrics,
    DateTime? now,
  }) {
    return showModalBottomSheet<DailyCheckin>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CheckinModalSheet(
        initialCheckin: initialCheckin,
        healthBiometrics: healthBiometrics,
        now: now,
      ),
    );
  }

  @override
  State<CheckinModalSheet> createState() => _CheckinModalSheetState();
}

class _CheckinModalSheetState extends State<CheckinModalSheet> {
  late double _sleepHours;
  late int _sleepQuality;
  late int _energyLevel;
  late int _stressLevel;
  late Set<String> _soreMuscles;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCheckin;
    final bio = widget.healthBiometrics;
    final rawSleep = initial?.sleepHours ?? bio?.sleepHours ?? 7.5;
    _sleepHours = ((rawSleep * 2).round() / 2).clamp(3.5, 11.0);
    _sleepQuality = (initial?.sleepQuality ?? bio?.inferredSleepQuality ?? 4)
        .clamp(1, 5);
    _energyLevel = (initial?.energyLevel ?? 4).clamp(1, 5);
    _stressLevel = (initial?.stressLevel ?? 2).clamp(1, 5);
    _soreMuscles = Set<String>.from(initial?.soreMuscles ?? const <String>[]);
    _notesController = TextEditingController(text: initial?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  ReadinessAssessment get _preview => widget.calculator.calculate(
    sleepHours: _sleepHours,
    sleepQuality: _sleepQuality,
    energyLevel: _energyLevel,
    stressLevel: _stressLevel,
    soreMuscles: _soreMuscles.toList(growable: false),
    restingHeartRateBpm: widget.healthBiometrics?.restingHeartRateBpm,
    hrvRmssdMs: widget.healthBiometrics?.hrvRmssdMs,
  );

  void _save() {
    final now = widget.now ?? DateTime.now();
    final assessment = _preview;
    final existing = widget.initialCheckin;
    final checkin = DailyCheckin(
      id: existing?.id,
      checkinDate: existing?.checkinDate ?? DailyCheckin.formatIsoDate(now),
      sleepHours: _sleepHours,
      sleepQuality: _sleepQuality,
      energyLevel: _energyLevel,
      stressLevel: _stressLevel,
      sorenessLevel: _soreMuscles.isEmpty
          ? 1
          : (_soreMuscles.length + 1).clamp(1, 5),
      soreMuscles: _soreMuscles.toList(growable: false),
      readinessScore: assessment.score,
      readinessStatus: assessment.level,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    Navigator.of(context).pop(checkin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final preview = _preview;

    final statusColor = switch (preview.level) {
      ReadinessLevel.optimal => colors.readinessGreen,
      ReadinessLevel.moderate => colors.readinessYellow,
      ReadinessLevel.low => colors.readinessRed,
      ReadinessLevel.pending => colors.readinessNeutral,
    };

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: colors.cardBorder),
              left: BorderSide(color: colors.cardBorder),
              right: BorderSide(color: colors.cardBorder),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.checkinTitle,
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            StatusPill(
                              label:
                                  '${preview.score}/100 · ${preview.level.localizedLabel(l10n)}',
                              color: statusColor,
                              icon: Icons.circle,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonClose,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    children: <Widget>[
                      if (widget.healthBiometrics != null &&
                          widget.healthBiometrics!.hasUsefulData) ...<Widget>[
                        SectionCard(
                          padding: const EdgeInsets.all(12),
                          borderColor: colors.readinessGreen.withValues(
                            alpha: 0.45,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              StatusPill(
                                label: l10n.healthConnectSyncedBadge,
                                color: colors.readinessGreen,
                                icon: Icons.watch_outlined,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                l10n.healthConnectBiometricsSummary(
                                  widget.healthBiometrics!.sleepHours != null
                                      ? '${widget.healthBiometrics!.sleepHours!.toStringAsFixed(1)}h'
                                      : '--',
                                  widget
                                              .healthBiometrics!
                                              .restingHeartRateBpm !=
                                          null
                                      ? '${widget.healthBiometrics!.restingHeartRateBpm!.round()} bpm'
                                      : '--',
                                  widget.healthBiometrics!.hrvRmssdMs != null
                                      ? '${widget.healthBiometrics!.hrvRmssdMs!.round()} ms'
                                      : '--',
                                ),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.checkinHealthConnectEditNote,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      SectionCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                const Icon(Icons.bedtime_outlined, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.checkinSleepHoursLabel,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const Spacer(),
                                Text(
                                  '${_sleepHours.toStringAsFixed(1)} h',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _sleepHours,
                              min: 3.5,
                              max: 11.0,
                              divisions: 15,
                              label: '${_sleepHours.toStringAsFixed(1)} h',
                              onChanged: (value) {
                                setState(() => _sleepHours = value);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ScaleSelectorCard(
                        icon: Icons.nights_stay_outlined,
                        title: l10n.checkinSleepQualityLabel,
                        lowLabel: l10n.checkinSleepQualityLow,
                        highLabel: l10n.checkinSleepQualityHigh,
                        value: _sleepQuality,
                        onChanged: (val) => setState(() => _sleepQuality = val),
                      ),
                      const SizedBox(height: 12),
                      _ScaleSelectorCard(
                        icon: Icons.bolt_outlined,
                        title: l10n.checkinEnergyLabel,
                        lowLabel: l10n.checkinEnergyLow,
                        highLabel: l10n.checkinEnergyHigh,
                        value: _energyLevel,
                        onChanged: (val) => setState(() => _energyLevel = val),
                      ),
                      const SizedBox(height: 12),
                      _ScaleSelectorCard(
                        icon: Icons.psychology_outlined,
                        title: l10n.checkinStressLabel,
                        lowLabel: l10n.checkinStressLow,
                        highLabel: l10n.checkinStressHigh,
                        value: _stressLevel,
                        onChanged: (val) => setState(() => _stressLevel = val),
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.checkinSoreMusclesLabel,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: ReadinessCalculatorService
                                  .commonSoreMuscleOptions
                                  .map(
                                    (muscle) => FilterChip(
                                      label: Text(
                                        LocalizedTagHelpers.soreMuscleLabel(
                                          muscle,
                                          l10n,
                                        ),
                                      ),
                                      selected: _soreMuscles.contains(muscle),
                                      onSelected: (selected) {
                                        setState(() {
                                          if (selected) {
                                            _soreMuscles.add(muscle);
                                          } else {
                                            _soreMuscles.remove(muscle);
                                          }
                                        });
                                      },
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: l10n.checkinNotesLabel,
                          hintText: l10n.checkinNotesHint,
                          filled: true,
                          fillColor: colorScheme.surfaceContainer,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    border: Border(
                      top: BorderSide(color: colorScheme.outlineVariant),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(l10n.checkinSaveBtn),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScaleSelectorCard extends StatelessWidget {
  const _ScaleSelectorCard({
    required this.icon,
    required this.title,
    required this.lowLabel,
    required this.highLabel,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String lowLabel;
  final String highLabel;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(title, style: theme.textTheme.titleSmall),
              const Spacer(),
              Text(
                '$value / 5',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < 5 ? 6 : 0),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text('$i', textAlign: TextAlign.center),
                      ),
                      showCheckmark: false,
                      selected: value == i,
                      onSelected: (_) => onChanged(i),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                lowLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                highLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
