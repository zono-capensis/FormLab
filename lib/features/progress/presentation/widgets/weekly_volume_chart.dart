import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/units/weight_unit_formatter.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/progress_analytics.dart';

/// Gráfica de barras limpias (`CustomPaint`) para el volumen semanal levantado.
class WeeklyVolumeChartCard extends StatelessWidget {
  const WeeklyVolumeChartCard({
    super.key,
    required this.points,
    required this.rangeLabel,
    this.weightUnit = WeightUnit.kg,
  });

  final List<WeeklyVolumePoint> points;
  final String rangeLabel;
  final WeightUnit weightUnit;

  static String formatCompactVolume(
    double kg, {
    WeightUnit unit = WeightUnit.kg,
  }) {
    final val = unit == WeightUnit.kg ? kg : kg * WeightUnitFormatter.lbPerKg;
    if (val >= 10000) {
      return '${(val / 1000).toStringAsFixed(0)}k';
    }
    if (val >= 1000) {
      return '${(val / 1000).toStringAsFixed(1)}k';
    }
    return val.round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final peak = points.isEmpty
        ? null
        : points.reduce((a, b) => a.volumeKg >= b.volumeKg ? a : b);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.bar_chart_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.progressWeeklyVolumeTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: peak != null
                    ? l10n
                          .progressWeeklyVolumePeak(
                            formatCompactVolume(
                              peak.volumeKg,
                              unit: weightUnit,
                            ),
                          )
                          .replaceAll(' kg', ' ${weightUnit.label}')
                    : rangeLabel,
                color: colorScheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.progressWeeklyVolumeSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (points.isEmpty)
            _ChartEmptyBox(
              icon: Icons.bar_chart_outlined,
              message: l10n.progressWeeklyVolumeEmpty,
            )
          else
            SizedBox(
              height: 185,
              width: double.infinity,
              child: CustomPaint(
                painter: _WeeklyVolumeBarPainter(
                  points: points,
                  weightUnit: weightUnit,
                  barColor: colorScheme.primary.withValues(alpha: 0.45),
                  peakBarColor: colorScheme.primary,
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

class _WeeklyVolumeBarPainter extends CustomPainter {
  _WeeklyVolumeBarPainter({
    required this.points,
    required this.weightUnit,
    required this.barColor,
    required this.peakBarColor,
    required this.gridColor,
    required this.labelStyle,
    required this.valueStyle,
  });

  final List<WeeklyVolumePoint> points;
  final WeightUnit weightUnit;
  final Color barColor;
  final Color peakBarColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final TextStyle valueStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const topPadding = 22.0;
    const bottomPadding = 26.0;
    const sidePadding = 8.0;

    final chartHeight = math.max(1.0, size.height - topPadding - bottomPadding);
    final chartWidth = math.max(1.0, size.width - sidePadding * 2);

    final maxVolume = points.fold<double>(
      0,
      (maxVal, p) => p.volumeKg > maxVal ? p.volumeKg : maxVal,
    );
    final safeMax = maxVolume > 0 ? maxVolume : 1.0;

    // Líneas horizontales guía sutiles.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPadding + chartHeight * (i / 3);
      canvas.drawLine(
        Offset(sidePadding, y),
        Offset(size.width - sidePadding, y),
        gridPaint,
      );
    }

    final slotWidth = chartWidth / points.length;
    final barWidth = math.min(34.0, slotWidth * 0.56);

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final ratio = (point.volumeKg / safeMax).clamp(0.0, 1.0);
      final barHeight = math.max(4.0, chartHeight * ratio);
      final isPeak = maxVolume > 0 && point.volumeKg == maxVolume;

      final centerX = sidePadding + slotWidth * i + slotWidth / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          centerX - barWidth / 2,
          topPadding + chartHeight - barHeight,
          barWidth,
          barHeight,
        ),
        topLeft: const Radius.circular(7),
        topRight: const Radius.circular(7),
      );

      final paint = Paint()..color = isPeak ? peakBarColor : barColor;
      canvas.drawRRect(rect, paint);

      // Etiqueta superior de volumen compacto.
      final valuePainter = TextPainter(
        text: TextSpan(
          text: WeeklyVolumeChartCard.formatCompactVolume(
            point.volumeKg,
            unit: weightUnit,
          ),
          style: isPeak
              ? valueStyle.copyWith(color: peakBarColor)
              : valueStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: slotWidth + 8);
      valuePainter.paint(
        canvas,
        Offset(
          centerX - valuePainter.width / 2,
          math.max(0, topPadding + chartHeight - barHeight - 16),
        ),
      );

      // Etiqueta inferior de fecha de inicio de semana.
      final labelPainter = TextPainter(
        text: TextSpan(text: point.label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: slotWidth + 6);
      labelPainter.paint(
        canvas,
        Offset(
          centerX - labelPainter.width / 2,
          size.height - bottomPadding + 8,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyVolumeBarPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.weightUnit != weightUnit ||
        oldDelegate.barColor != barColor ||
        oldDelegate.peakBarColor != peakBarColor;
  }
}

class _ChartEmptyBox extends StatelessWidget {
  const _ChartEmptyBox({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 28, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
