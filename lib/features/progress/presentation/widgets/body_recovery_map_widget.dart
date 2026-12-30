import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../workout/presentation/exercise_catalog_page.dart';
import '../../domain/muscle_recovery_service.dart';

enum BodyMapSide { front, back }

/// Mapa corporal interactivo (Frente y Espalda) coloreado según recuperación muscular.
class BodyRecoveryMapWidget extends StatefulWidget {
  const BodyRecoveryMapWidget({
    super.key,
    required this.report,
    this.lowImpactMode = false,
    this.onOpenMuscleExercises,
  });

  final BodyRecoveryReport report;
  final bool lowImpactMode;
  final ValueChanged<BodyMuscleZone>? onOpenMuscleExercises;

  @override
  State<BodyRecoveryMapWidget> createState() => _BodyRecoveryMapWidgetState();
}

class _BodyRecoveryMapWidgetState extends State<BodyRecoveryMapWidget> {
  BodyMapSide _selectedSide = BodyMapSide.front;
  BodyMuscleZone? _highlightedZone;

  static Color colorForStatus(
    MuscleRecoveryStatus status,
    FormLabColors colors,
  ) {
    return switch (status) {
      MuscleRecoveryStatus.fresh => colors.readinessGreen,
      MuscleRecoveryStatus.recovering => colors.readinessYellow,
      MuscleRecoveryStatus.fatigued => colors.readinessRed,
    };
  }

  void _handleZoneTap(BodyMuscleZone zone) {
    setState(() => _highlightedZone = zone);
    final state = widget.report.stateFor(zone);
    _showZoneDetailSheet(context, state);
  }

  void _openExercisesFor(BuildContext context, BodyMuscleZone zone) {
    final customHandler = widget.onOpenMuscleExercises;
    if (customHandler != null) {
      customHandler(zone);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExerciseCatalogPage(
          initialMuscle: zone.catalogMuscleGroup,
          initialLowImpactOnly: widget.lowImpactMode,
        ),
      ),
    );
  }

  String _formatLastTrained(BuildContext context, DateTime? lastTrained) {
    final l10n = context.l10n;
    if (lastTrained == null) {
      return l10n.bodyMapNeverTrained;
    }
    final diff = widget.report.generatedAt.difference(lastTrained);
    if (diff.inHours < 24) {
      final hours = diff.inHours < 1 ? 1 : diff.inHours;
      return l10n.bodyMapLastTrained(l10n.bodyMapHoursAgo(hours));
    }
    return l10n.bodyMapLastTrained(l10n.bodyMapDaysAgo(diff.inDays));
  }

  Future<void> _showZoneDetailSheet(
    BuildContext context,
    MuscleRecoveryState state,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final accent = colorForStatus(state.status, colors);
    final zoneLabel = state.zone.localizedLabel(l10n);

    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(zoneLabel, style: theme.textTheme.titleLarge),
                  ),
                  StatusPill(
                    label: state.status.localizedLabel(l10n),
                    color: accent,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Text(
                    l10n.bodyMapRecoveryPercent(state.recoveryPercent),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: state.recoveryPercent / 100.0,
                  minHeight: 8,
                  backgroundColor: colorScheme.surfaceContainerHigh,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _formatLastTrained(context, state.lastTrainedAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.layers_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.bodyMapWeeklySets(state.weeklyEffectiveSets),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (state.isReportedSore) ...<Widget>[
                const SizedBox(height: 10),
                StatusPill(
                  label: l10n.bodyMapSoreTag,
                  color: colors.readinessRed,
                  icon: Icons.warning_amber_rounded,
                ),
              ],
              if (widget.lowImpactMode) ...<Widget>[
                const SizedBox(height: 8),
                StatusPill(
                  label: l10n.bodyMapLowImpactApplied,
                  color: colors.readinessGreen,
                  icon: Icons.health_and_safety_outlined,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openExercisesFor(context, state.zone);
                  },
                  icon: const Icon(Icons.fitness_center_rounded, size: 18),
                  label: Text(l10n.bodyMapViewExercisesBtn(zoneLabel)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.accessibility_new_rounded,
                color: colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.bodyMapTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.bodyMapSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          // Legend row
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _LegendDot(
                color: colors.readinessGreen,
                label: '${l10n.bodyMapStatusFresh} (80–100%)',
              ),
              _LegendDot(
                color: colors.readinessYellow,
                label: '${l10n.bodyMapStatusRecovering} (40–79%)',
              ),
              _LegendDot(
                color: colors.readinessRed,
                label: '${l10n.bodyMapStatusFatigued} (<40%)',
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final showSideBySide = constraints.maxWidth >= 560;
              if (showSideBySide) {
                return Row(
                  children: <Widget>[
                    Expanded(
                      child: _BodySilhouettePane(
                        side: BodyMapSide.front,
                        title: l10n.bodyMapFrontView,
                        report: widget.report,
                        highlightedZone: _highlightedZone,
                        onTapZone: _handleZoneTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _BodySilhouettePane(
                        side: BodyMapSide.back,
                        title: l10n.bodyMapBackView,
                        report: widget.report,
                        highlightedZone: _highlightedZone,
                        onTapZone: _handleZoneTap,
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<BodyMapSide>(
                      segments: <ButtonSegment<BodyMapSide>>[
                        ButtonSegment<BodyMapSide>(
                          value: BodyMapSide.front,
                          label: Text(l10n.bodyMapFrontView),
                        ),
                        ButtonSegment<BodyMapSide>(
                          value: BodyMapSide.back,
                          label: Text(l10n.bodyMapBackView),
                        ),
                      ],
                      selected: <BodyMapSide>{_selectedSide},
                      onSelectionChanged: (selection) {
                        setState(() => _selectedSide = selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  _BodySilhouettePane(
                    side: _selectedSide,
                    title: _selectedSide == BodyMapSide.front
                        ? l10n.bodyMapFrontView
                        : l10n.bodyMapBackView,
                    report: widget.report,
                    highlightedZone: _highlightedZone,
                    onTapZone: _handleZoneTap,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          // Quick-tap muscle zone chips for accessible inspection
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: BodyMuscleZone.values
                .map((zone) {
                  final state = widget.report.stateFor(zone);
                  final accent = colorForStatus(state.status, colors);
                  return InkWell(
                    onTap: () => _handleZoneTap(zone),
                    borderRadius: BorderRadius.circular(999),
                    child: StatusPill(
                      label:
                          '${zone.localizedLabel(l10n)} ${state.recoveryPercent}%',
                      color: accent,
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BodyZoneHitBox {
  const _BodyZoneHitBox(this.zone, this.normalizedRect);

  final BodyMuscleZone zone;
  final Rect normalizedRect;
}

class _BodySilhouettePane extends StatelessWidget {
  const _BodySilhouettePane({
    required this.side,
    required this.title,
    required this.report,
    required this.highlightedZone,
    required this.onTapZone,
  });

  final BodyMapSide side;
  final String title;
  final BodyRecoveryReport report;
  final BodyMuscleZone? highlightedZone;
  final ValueChanged<BodyMuscleZone> onTapZone;

  static const List<_BodyZoneHitBox> _frontBoxes = <_BodyZoneHitBox>[
    // Shoulders
    _BodyZoneHitBox(
      BodyMuscleZone.shoulders,
      Rect.fromLTWH(0.24, 0.16, 0.12, 0.085),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.shoulders,
      Rect.fromLTWH(0.64, 0.16, 0.12, 0.085),
    ),
    // Chest
    _BodyZoneHitBox(
      BodyMuscleZone.chest,
      Rect.fromLTWH(0.36, 0.18, 0.28, 0.115),
    ),
    // Biceps
    _BodyZoneHitBox(
      BodyMuscleZone.biceps,
      Rect.fromLTWH(0.21, 0.25, 0.11, 0.13),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.biceps,
      Rect.fromLTWH(0.68, 0.25, 0.11, 0.13),
    ),
    // Forearms
    _BodyZoneHitBox(
      BodyMuscleZone.forearms,
      Rect.fromLTWH(0.17, 0.39, 0.10, 0.13),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.forearms,
      Rect.fromLTWH(0.73, 0.39, 0.10, 0.13),
    ),
    // Core
    _BodyZoneHitBox(BodyMuscleZone.core, Rect.fromLTWH(0.39, 0.31, 0.22, 0.18)),
    // Quads
    _BodyZoneHitBox(
      BodyMuscleZone.quads,
      Rect.fromLTWH(0.34, 0.52, 0.14, 0.22),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.quads,
      Rect.fromLTWH(0.52, 0.52, 0.14, 0.22),
    ),
    // Calves (lower legs)
    _BodyZoneHitBox(
      BodyMuscleZone.calves,
      Rect.fromLTWH(0.35, 0.76, 0.12, 0.17),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.calves,
      Rect.fromLTWH(0.53, 0.76, 0.12, 0.17),
    ),
  ];

  static const List<_BodyZoneHitBox> _backBoxes = <_BodyZoneHitBox>[
    // Rear shoulders
    _BodyZoneHitBox(
      BodyMuscleZone.shoulders,
      Rect.fromLTWH(0.24, 0.16, 0.12, 0.085),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.shoulders,
      Rect.fromLTWH(0.64, 0.16, 0.12, 0.085),
    ),
    // Back (traps, lats, mid/lower back)
    _BodyZoneHitBox(BodyMuscleZone.back, Rect.fromLTWH(0.35, 0.17, 0.30, 0.27)),
    // Triceps
    _BodyZoneHitBox(
      BodyMuscleZone.triceps,
      Rect.fromLTWH(0.21, 0.25, 0.11, 0.13),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.triceps,
      Rect.fromLTWH(0.68, 0.25, 0.11, 0.13),
    ),
    // Forearms
    _BodyZoneHitBox(
      BodyMuscleZone.forearms,
      Rect.fromLTWH(0.17, 0.39, 0.10, 0.13),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.forearms,
      Rect.fromLTWH(0.73, 0.39, 0.10, 0.13),
    ),
    // Glutes
    _BodyZoneHitBox(
      BodyMuscleZone.glutes,
      Rect.fromLTWH(0.35, 0.45, 0.30, 0.115),
    ),
    // Hamstrings
    _BodyZoneHitBox(
      BodyMuscleZone.hamstrings,
      Rect.fromLTWH(0.34, 0.58, 0.14, 0.17),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.hamstrings,
      Rect.fromLTWH(0.52, 0.58, 0.14, 0.17),
    ),
    // Calves
    _BodyZoneHitBox(
      BodyMuscleZone.calves,
      Rect.fromLTWH(0.35, 0.77, 0.12, 0.16),
    ),
    _BodyZoneHitBox(
      BodyMuscleZone.calves,
      Rect.fromLTWH(0.53, 0.77, 0.12, 0.16),
    ),
  ];

  List<_BodyZoneHitBox> get _boxes =>
      side == BodyMapSide.front ? _frontBoxes : _backBoxes;

  void _onTapCanvas(Offset localPosition, Size size) {
    final nx = localPosition.dx / size.width;
    final ny = localPosition.dy / size.height;
    final point = Offset(nx, ny);
    for (final box in _boxes) {
      if (box.normalizedRect.inflate(0.015).contains(point)) {
        onTapZone(box.zone);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 210,
            height: 270,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) =>
                      _onTapCanvas(details.localPosition, canvasSize),
                  child: CustomPaint(
                    size: canvasSize,
                    painter: _BodyMapPainter(
                      boxes: _boxes,
                      report: report,
                      highlightedZone: highlightedZone,
                      colors: colors,
                      silhouetteFill: colorScheme.surfaceContainerHighest,
                      silhouetteStroke: colorScheme.outline.withValues(
                        alpha: 0.55,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyMapPainter extends CustomPainter {
  const _BodyMapPainter({
    required this.boxes,
    required this.report,
    required this.highlightedZone,
    required this.colors,
    required this.silhouetteFill,
    required this.silhouetteStroke,
  });

  final List<_BodyZoneHitBox> boxes;
  final BodyRecoveryReport report;
  final BodyMuscleZone? highlightedZone;
  final FormLabColors colors;
  final Color silhouetteFill;
  final Color silhouetteStroke;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyFill = Paint()..color = silhouetteFill;
    final bodyStroke = Paint()
      ..color = silhouetteStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // Head
    final headCenter = Offset(w * 0.5, h * 0.08);
    final headRadius = w * 0.082;
    canvas.drawCircle(headCenter, headRadius, bodyFill);
    canvas.drawCircle(headCenter, headRadius, bodyStroke);

    // Neck
    final neckRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.455, h * 0.132, w * 0.09, h * 0.042),
      const Radius.circular(6),
    );
    canvas.drawRRect(neckRect, bodyFill);

    // Base Torso Silhouette
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.34, h * 0.165, w * 0.32, h * 0.345),
      const Radius.circular(20),
    );
    canvas.drawRRect(torsoRect, bodyFill);
    canvas.drawRRect(torsoRect, bodyStroke);

    // Base Arms Silhouette (left & right)
    final leftArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.17, h * 0.175, w * 0.15, h * 0.36),
      const Radius.circular(14),
    );
    final rightArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.68, h * 0.175, w * 0.15, h * 0.36),
      const Radius.circular(14),
    );
    canvas.drawRRect(leftArm, bodyFill);
    canvas.drawRRect(rightArm, bodyFill);

    // Base Legs Silhouette
    final leftLeg = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.34, h * 0.50, w * 0.145, h * 0.45),
      const Radius.circular(16),
    );
    final rightLeg = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.515, h * 0.50, w * 0.145, h * 0.45),
      const Radius.circular(16),
    );
    canvas.drawRRect(leftLeg, bodyFill);
    canvas.drawRRect(rightLeg, bodyFill);

    // Paint dynamic colored muscle zones
    for (final box in boxes) {
      final state = report.stateFor(box.zone);
      final baseColor = _BodyRecoveryMapWidgetState.colorForStatus(
        state.status,
        colors,
      );
      final isSelected = highlightedZone == box.zone;

      final rect = Rect.fromLTWH(
        box.normalizedRect.left * w,
        box.normalizedRect.top * h,
        box.normalizedRect.width * w,
        box.normalizedRect.height * h,
      );
      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(rect.shortestSide * 0.34),
      );

      final fillPaint = Paint()
        ..color = baseColor.withValues(alpha: isSelected ? 0.92 : 0.72);
      final borderPaint = Paint()
        ..color = isSelected ? Colors.white : baseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.2 : 1.1;

      canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BodyMapPainter oldDelegate) {
    return oldDelegate.report != report ||
        oldDelegate.highlightedZone != highlightedZone ||
        oldDelegate.boxes != boxes;
  }
}
