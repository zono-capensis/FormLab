import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../workout/domain/exercise.dart';
import '../../domain/progress_analytics.dart';

enum _ExerciseChartMetric { estimated1Rm, maxWeight }

/// Tarjeta de progresión por ejercicio con selector, insignia PR y curva `CustomPaint`.
class ExerciseProgressionCard extends StatefulWidget {
  const ExerciseProgressionCard({
    super.key,
    required this.catalog,
    required this.exerciseHistoryCounts,
    required this.selectedExercise,
    required this.report,
    required this.onSelectExercise,
    this.weightUnit = WeightUnit.kg,
  });

  final List<Exercise> catalog;
  final Map<String, int> exerciseHistoryCounts;
  final Exercise selectedExercise;
  final ExerciseProgressionReport report;
  final ValueChanged<Exercise> onSelectExercise;
  final WeightUnit weightUnit;

  @override
  State<ExerciseProgressionCard> createState() =>
      _ExerciseProgressionCardState();
}

class _ExerciseProgressionCardState extends State<ExerciseProgressionCard> {
  _ExerciseChartMetric _metric = _ExerciseChartMetric.estimated1Rm;

  List<Exercise> get _orderedCatalog {
    final copy = List<Exercise>.from(widget.catalog)
      ..sort((a, b) {
        final countA = widget.exerciseHistoryCounts[a.id] ?? 0;
        final countB = widget.exerciseHistoryCounts[b.id] ?? 0;
        if (countA != countB) {
          return countB.compareTo(countA);
        }
        return a.name.compareTo(b.name);
      });
    return copy;
  }

  String _formatWeight(double kg) {
    return WeightUnitFormatter.formatWithUnit(kg, widget.weightUnit);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;
    final ordered = _orderedCatalog;
    final pr = widget.report.personalRecord;
    final points = widget.report.points;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.show_chart_rounded,
                size: 20,
                color: colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.progressExerciseTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (pr != null)
                StatusPill(
                  label: l10n.progressExercisePrBadge(
                    _formatWeight(pr.maxWeightKg),
                  ),
                  color: colors.readinessGreen,
                  icon: Icons.emoji_events_outlined,
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: widget.selectedExercise.id,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.progressExerciseLabel,
              filled: true,
              fillColor: colorScheme.surfaceContainerHigh,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            items: ordered
                .map((exercise) {
                  final count = widget.exerciseHistoryCounts[exercise.id] ?? 0;
                  final suffix = count > 0 ? ' ($count)' : '';
                  return DropdownMenuItem<String>(
                    value: exercise.id,
                    child: Text(
                      '${exercise.name}$suffix',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                })
                .toList(growable: false),
            onChanged: (selectedId) {
              if (selectedId == null) {
                return;
              }
              final found = ordered
                  .where((e) => e.id == selectedId)
                  .firstOrNull;
              if (found != null) {
                widget.onSelectExercise(found);
              }
            },
          ),
          if (pr != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.readinessGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.readinessGreen.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.workspace_premium_outlined,
                    color: colors.readinessGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.progressExercisePrDetail(
                        _formatWeight(pr.maxWeightKg),
                        pr.repsAtMaxWeight,
                        _formatWeight(pr.bestEstimated1RmKg),
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: _ExerciseChartMetric.values
                .map(
                  (metric) => ChoiceChip(
                    label: Text(
                      metric == _ExerciseChartMetric.estimated1Rm
                          ? l10n.progressMetric1Rm
                          : l10n.progressMetricMaxWeight,
                    ),
                    selected: _metric == metric,
                    onSelected: (_) => setState(() => _metric = metric),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 14),
          if (points.length < 2)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.timeline_rounded,
                    size: 28,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    points.isEmpty
                        ? l10n.progressExerciseEmpty
                        : l10n.progressExerciseSingle(
                            _formatWeight(points.first.maxWeightKg),
                          ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 190,
              width: double.infinity,
              child: CustomPaint(
                painter: _ExerciseLineChartPainter(
                  points: points,
                  weightUnit: widget.weightUnit,
                  useEstimated1Rm: _metric == _ExerciseChartMetric.estimated1Rm,
                  lineColor: colorScheme.secondary,
                  peakColor: colors.readinessGreen,
                  gridColor: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  labelStyle: theme.textTheme.labelSmall!.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                  valueStyle: theme.textTheme.labelSmall!.copyWith(
                    color: colorScheme.onSurface,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExerciseLineChartPainter extends CustomPainter {
  _ExerciseLineChartPainter({
    required this.points,
    required this.weightUnit,
    required this.useEstimated1Rm,
    required this.lineColor,
    required this.peakColor,
    required this.gridColor,
    required this.labelStyle,
    required this.valueStyle,
  });

  final List<ExerciseProgressPoint> points;
  final WeightUnit weightUnit;
  final bool useEstimated1Rm;
  final Color lineColor;
  final Color peakColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  double _valueFor(ExerciseProgressPoint p) {
    final kg = useEstimated1Rm ? p.estimated1RmKg : p.maxWeightKg;
    return WeightUnitFormatter.kgToDisplay(kg, weightUnit);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }

    const topPadding = 24.0;
    const bottomPadding = 26.0;
    const leftPadding = 16.0;
    const rightPadding = 16.0;

    final chartWidth = math.max(1.0, size.width - leftPadding - rightPadding);
    final chartHeight = math.max(1.0, size.height - topPadding - bottomPadding);

    final values = points.map(_valueFor).toList(growable: false);
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = maxVal - minVal;
    final yMin = span > 0
        ? math.max(0.0, minVal - span * 0.2)
        : math.max(0.0, minVal - 5);
    final yMax = span > 0 ? maxVal + span * 0.15 : maxVal + 5;
    final safeRange = math.max(1.0, yMax - yMin);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPadding + chartHeight * (i / 3);
      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );
    }

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = leftPadding + (chartWidth * i / (points.length - 1));
      final normalizedY = ((values[i] - yMin) / safeRange).clamp(0.0, 1.0);
      final y = topPadding + chartHeight * (1.0 - normalizedY);
      offsets.add(Offset(x, y));
    }

    // Área translúcida bajo la línea.
    final areaPath = Path()..moveTo(offsets.first.dx, topPadding + chartHeight);
    for (final offset in offsets) {
      areaPath.lineTo(offset.dx, offset.dy);
    }
    areaPath
      ..lineTo(offsets.last.dx, topPadding + chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              lineColor.withValues(alpha: 0.28),
              lineColor.withValues(alpha: 0.02),
            ],
          ).createShader(
            Rect.fromLTWH(leftPadding, topPadding, chartWidth, chartHeight),
          );
    canvas.drawPath(areaPath, areaPaint);

    // Línea principal de progresión.
    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Marcadores y etiquetas.
    for (var i = 0; i < offsets.length; i++) {
      final offset = offsets[i];
      final val = values[i];
      final isPeak = val == maxVal && maxVal > 0;
      final dotColor = isPeak ? peakColor : lineColor;

      canvas.drawCircle(offset, isPeak ? 5.2 : 4.0, Paint()..color = dotColor);

      final showValue =
          points.length <= 6 || i == 0 || i == points.length - 1 || isPeak;
      if (showValue) {
        final formatted = val == val.roundToDouble()
            ? '${val.toInt()}'
            : val.toStringAsFixed(1);
        final vp = TextPainter(
          text: TextSpan(
            text: formatted,
            style: isPeak ? valueStyle.copyWith(color: peakColor) : valueStyle,
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (offset.dx - vp.width / 2).clamp(0.0, size.width - vp.width);
        vp.paint(canvas, Offset(dx, math.max(0, offset.dy - 17)));
      }

      final showLabel =
          points.length <= 5 ||
          i == 0 ||
          i == points.length - 1 ||
          i == points.length ~/ 2;
      if (showLabel) {
        final lp = TextPainter(
          text: TextSpan(text: points[i].label, style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (offset.dx - lp.width / 2).clamp(0.0, size.width - lp.width);
        lp.paint(canvas, Offset(dx, size.height - bottomPadding + 8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ExerciseLineChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.weightUnit != weightUnit ||
        oldDelegate.useEstimated1Rm != useEstimated1Rm ||
        oldDelegate.lineColor != lineColor;
  }
}
