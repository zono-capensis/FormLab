import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/section_card.dart';
import '../../domain/exercise.dart';

enum _GuideArchetype { push, pull, squat, hinge, core, pool, isolation }

/// Guía visual híbrida 100% offline para el panel de postura (*¿Cómo se hace?*).
///
/// Si el ejercicio incluye un asset local empaquetado (`assets/exercises/...`),
/// lo reproduce en bucle. En caso contrario, dibuja una animación vectorial ligera
/// de 2 fases (*Inicio → Ejecución*) basada en el patrón biomecánico con controles
/// de Pausa/Reanudar y velocidad (`0.5x` / `1x`).
class ExerciseVisualGuideWidget extends StatefulWidget {
  const ExerciseVisualGuideWidget({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<ExerciseVisualGuideWidget> createState() =>
      _ExerciseVisualGuideWidgetState();
}

class _ExerciseVisualGuideWidgetState extends State<ExerciseVisualGuideWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _phaseHoldTimer;

  bool _isPaused = false;
  double _speedMultiplier = 1.0; // 1.0x or 0.5x
  bool _hasBundledAsset = false;

  static const int _basePhaseDurationMs = 900;
  static const Duration _phaseHoldDuration = Duration(milliseconds: 450);

  Duration get _currentPhaseDuration =>
      Duration(milliseconds: (_basePhaseDurationMs / _speedMultiplier).round());

  _GuideArchetype get _archetype {
    if (widget.exercise.environment == ExerciseEnvironment.pool) {
      return _GuideArchetype.pool;
    }
    return switch (widget.exercise.movementPattern) {
      MovementPattern.horizontalPush ||
      MovementPattern.verticalPush => _GuideArchetype.push,
      MovementPattern.horizontalPull ||
      MovementPattern.verticalPull => _GuideArchetype.pull,
      MovementPattern.kneeDominant => _GuideArchetype.squat,
      MovementPattern.hipHinge => _GuideArchetype.hinge,
      MovementPattern.core => _GuideArchetype.core,
      MovementPattern.isolation => _GuideArchetype.isolation,
      MovementPattern.lowImpactCardio => _GuideArchetype.squat,
    };
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _currentPhaseDuration,
    )..addStatusListener(_onAnimationStatus);

    _checkBundledAsset();
    _scheduleNextPhase();
  }

  @override
  void dispose() {
    _phaseHoldTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkBundledAsset() async {
    final path = widget.exercise.mediaAsset;
    if (path == null || path.isEmpty) {
      return;
    }
    try {
      await rootBundle.load(path);
      if (mounted) {
        setState(() => _hasBundledAsset = true);
      }
    } catch (_) {
      // Sin archivo multimedia local → usa la animación vectorial offline.
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (_isPaused) {
      return;
    }
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _scheduleNextPhase();
    }
  }

  void _scheduleNextPhase() {
    _phaseHoldTimer?.cancel();
    if (_isPaused || !mounted) {
      return;
    }
    _phaseHoldTimer = Timer(_phaseHoldDuration, () {
      if (!mounted || _isPaused) {
        return;
      }
      _controller.duration = _currentPhaseDuration;
      if (_controller.value >= 0.5) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    });
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });
    if (_isPaused) {
      _phaseHoldTimer?.cancel();
      _controller.stop();
    } else {
      _scheduleNextPhase();
    }
  }

  void _toggleSpeed() {
    setState(() {
      _speedMultiplier = _speedMultiplier == 1.0 ? 0.5 : 1.0;
    });
    _controller.duration = _currentPhaseDuration;
    if (!_isPaused && _controller.isAnimating) {
      if (_controller.status == AnimationStatus.reverse) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            colorScheme.surfaceContainerHigh,
            colorScheme.surfaceContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusPill(
                label: l10n.detailVisualBadge,
                color: colorScheme.primary,
                icon: Icons.animation_rounded,
              ),
              const Spacer(),
              Text(
                widget.exercise.movementPattern.localizedLabel(l10n),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_hasBundledAsset && widget.exercise.mediaAsset != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  widget.exercise.mediaAsset!,
                  fit: BoxFit.contain,
                ),
              ),
            )
          else
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final curved = Curves.easeInOutCubic.transform(
                  _controller.value,
                );
                final isExecutionPhase = curved >= 0.5;
                return Column(
                  children: <Widget>[
                    Container(
                      height: 156,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      ),
                      child: Stack(
                        children: <Widget>[
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _BiomechanicalGuidePainter(
                                archetype: _archetype,
                                progress: curved,
                                primaryColor: colorScheme.primary,
                                secondaryColor: colorScheme.secondary,
                                bodyColor: colorScheme.onSurface,
                                guideColor: colorScheme.outlineVariant,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 10,
                            child: StatusPill(
                              label: isExecutionPhase
                                  ? l10n.visualGuidePhaseExecution
                                  : l10n.visualGuidePhaseStart,
                              color: isExecutionPhase
                                  ? colors.readinessGreen
                                  : colorScheme.secondary,
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            right: 10,
                            child: Text(
                              l10n.visualGuideOfflineLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: _togglePause,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          icon: Icon(
                            _isPaused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            size: 16,
                          ),
                          label: Text(
                            _isPaused
                                ? l10n.visualGuideResume
                                : l10n.visualGuidePause,
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _toggleSpeed,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          icon: const Icon(Icons.speed_rounded, size: 16),
                          label: Text(
                            l10n.visualGuideSpeed(
                              _speedMultiplier == 1.0 ? '1x' : '0.5x',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _GuideMuscleChip(
                prefix: l10n.detailPrimaryMusclePrefix,
                label: widget.exercise.primaryMuscle.localizedLabel(l10n),
                highlighted: true,
              ),
              for (final muscle in widget.exercise.secondaryMuscles)
                _GuideMuscleChip(prefix: '', label: muscle, highlighted: false),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuideMuscleChip extends StatelessWidget {
  const _GuideMuscleChip({
    required this.prefix,
    required this.label,
    required this.highlighted,
  });

  final String prefix;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlighted
              ? colorScheme.primary.withValues(alpha: 0.45)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        highlighted ? '$prefix: $label' : label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: highlighted
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _BiomechanicalGuidePainter extends CustomPainter {
  const _BiomechanicalGuidePainter({
    required this.archetype,
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
    required this.bodyColor,
    required this.guideColor,
  });

  final _GuideArchetype archetype;
  final double progress;
  final Color primaryColor;
  final Color secondaryColor;
  final Color bodyColor;
  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final floorY = h * 0.84;

    final floorPaint = Paint()
      ..color = guideColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;

    final limbPaint = Paint()
      ..color = bodyColor.withValues(alpha: 0.88)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final accentPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.25 + progress * 0.2);

    if (archetype != _GuideArchetype.pool) {
      canvas.drawLine(
        Offset(w * 0.16, floorY),
        Offset(w * 0.84, floorY),
        floorPaint,
      );
    }

    switch (archetype) {
      case _GuideArchetype.squat:
        _paintSquat(canvas, w, h, floorY, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.hinge:
        _paintHinge(canvas, w, h, floorY, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.push:
        _paintPush(canvas, w, h, floorY, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.pull:
        _paintPull(canvas, w, h, floorY, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.core:
        _paintCore(canvas, w, h, floorY, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.pool:
        _paintPool(canvas, w, h, limbPaint, accentPaint, glowPaint);
      case _GuideArchetype.isolation:
        _paintIsolation(
          canvas,
          w,
          h,
          floorY,
          limbPaint,
          accentPaint,
          glowPaint,
        );
    }
  }

  void _paintSquat(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final cx = w * 0.5;
    final hipY = h * (0.52 + 0.16 * progress);
    final hipX = cx - w * 0.05 * progress;
    final kneeX = cx + w * 0.055 * progress;
    final kneeY = h * (0.68 + 0.03 * progress);
    final ankle = Offset(cx, floorY);
    final shoulder = Offset(hipX + w * 0.03 * progress, hipY - h * 0.22);
    final head = Offset(shoulder.dx + 4, shoulder.dy - 14);

    canvas.drawCircle(Offset(kneeX, (hipY + kneeY) / 2), 16, glow);
    canvas.drawLine(ankle, Offset(kneeX, kneeY), limb);
    canvas.drawLine(Offset(kneeX, kneeY), Offset(hipX, hipY), accent);
    canvas.drawLine(Offset(hipX, hipY), shoulder, limb);
    canvas.drawCircle(head, 9, limb);
    // Barbell indicator across shoulders
    canvas.drawLine(
      Offset(shoulder.dx - 16, shoulder.dy - 2),
      Offset(shoulder.dx + 16, shoulder.dy - 2),
      accent,
    );
  }

  void _paintHinge(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final cx = w * 0.48;
    final ankle = Offset(cx, floorY);
    final knee = Offset(cx + 4, h * 0.67);
    final hip = Offset(cx - w * 0.07 * progress, h * (0.50 + 0.03 * progress));
    final torsoAngle = -math.pi / 2 + 1.15 * progress;
    final torsoLen = h * 0.25;
    final shoulder = Offset(
      hip.dx + math.cos(torsoAngle) * torsoLen,
      hip.dy + math.sin(torsoAngle) * torsoLen,
    );
    final head = Offset(
      shoulder.dx + math.cos(torsoAngle) * 14,
      shoulder.dy + math.sin(torsoAngle) * 14,
    );
    final hand = Offset(shoulder.dx + 2, shoulder.dy + h * 0.24);

    canvas.drawCircle(hip, 16, glow);
    canvas.drawLine(ankle, knee, limb);
    canvas.drawLine(knee, hip, accent);
    canvas.drawLine(hip, shoulder, accent);
    canvas.drawLine(shoulder, hand, limb);
    canvas.drawCircle(head, 9, limb);
    canvas.drawCircle(hand, 5, accent);
  }

  void _paintPush(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final cx = w * 0.5;
    final benchY = floorY - 14;
    // Bench
    canvas.drawLine(
      Offset(cx - 46, benchY),
      Offset(cx + 38, benchY),
      Paint()
        ..color = guideColor
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    final shoulder = Offset(cx - 12, benchY - 6);
    final hip = Offset(cx + 26, benchY - 6);
    final head = Offset(cx - 32, benchY - 8);
    final handY = benchY - 18 - 34 * progress;
    final elbowY = benchY - 4 - 22 * progress;
    final elbow = Offset(shoulder.dx - 10 * (1 - progress), elbowY);
    final hand = Offset(shoulder.dx, handY);

    canvas.drawCircle(shoulder, 15, glow);
    canvas.drawLine(hip, shoulder, limb);
    canvas.drawLine(shoulder, elbow, accent);
    canvas.drawLine(elbow, hand, accent);
    canvas.drawCircle(head, 8, limb);
    canvas.drawLine(
      Offset(hand.dx - 18, hand.dy),
      Offset(hand.dx + 18, hand.dy),
      Paint()
        ..color = secondaryColor
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintPull(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final cx = w * 0.52;
    final hip = Offset(cx, floorY - 22);
    final shoulder = Offset(cx + 4, h * 0.42);
    final head = Offset(cx + 4, h * 0.30);
    final handX = cx - 44 + 28 * progress;
    final elbowX = cx - 18 + 26 * progress;
    final elbowY = shoulder.dy + 14;
    final hand = Offset(handX, shoulder.dy + 10);

    // Cable line
    canvas.drawLine(
      Offset(w * 0.24, shoulder.dy + 10),
      hand,
      Paint()
        ..color = secondaryColor
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(shoulder, 16, glow);
    canvas.drawLine(hip, shoulder, limb);
    canvas.drawLine(hip, Offset(cx - 16, floorY), limb);
    canvas.drawLine(shoulder, Offset(elbowX, elbowY), accent);
    canvas.drawLine(Offset(elbowX, elbowY), hand, accent);
    canvas.drawCircle(head, 9, limb);
  }

  void _paintCore(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final lift = 4 * math.sin(progress * math.pi);
    final ankle = Offset(w * 0.72, floorY - 2);
    final hip = Offset(w * 0.52, floorY - 26 - lift);
    final shoulder = Offset(w * 0.32, floorY - 30 - lift);
    final elbow = Offset(w * 0.32, floorY - 4);
    final hand = Offset(w * 0.24, floorY - 4);
    final head = Offset(w * 0.23, floorY - 32 - lift);

    canvas.drawCircle(Offset(w * 0.44, floorY - 28 - lift), 18, glow);
    canvas.drawLine(ankle, hip, limb);
    canvas.drawLine(hip, shoulder, accent);
    canvas.drawLine(shoulder, elbow, limb);
    canvas.drawLine(elbow, hand, limb);
    canvas.drawCircle(head, 8, limb);
  }

  void _paintPool(
    Canvas canvas,
    double w,
    double h,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final waterPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    for (var row = 0; row < 2; row++) {
      final baseY = h * (0.64 + row * 0.14);
      final path = Path();
      for (var x = w * 0.14; x <= w * 0.86; x += 6) {
        final wave = math.sin((x / 20) + progress * math.pi * 2 + row) * 4;
        if (x == w * 0.14) {
          path.moveTo(x, baseY + wave);
        } else {
          path.lineTo(x, baseY + wave);
        }
      }
      canvas.drawPath(path, waterPaint);
    }

    // Swimmer / Aqua figure moving smoothly across water
    final cx = w * 0.5;
    final cy = h * 0.52;
    final kick = 12 * math.sin(progress * math.pi * 2);
    final strokeY = -16 * math.sin(progress * math.pi);

    canvas.drawCircle(Offset(cx, cy), 20, glow);
    canvas.drawLine(Offset(cx - 30, cy), Offset(cx + 22, cy), accent);
    canvas.drawLine(Offset(cx - 30, cy), Offset(cx - 52, cy + kick), limb);
    canvas.drawLine(Offset(cx - 30, cy), Offset(cx - 50, cy - kick), limb);
    canvas.drawLine(Offset(cx + 12, cy), Offset(cx + 36, cy + strokeY), accent);
    canvas.drawCircle(Offset(cx + 32, cy - 4), 8, limb);
  }

  void _paintIsolation(
    Canvas canvas,
    double w,
    double h,
    double floorY,
    Paint limb,
    Paint accent,
    Paint glow,
  ) {
    final cx = w * 0.5;
    final hip = Offset(cx, floorY - 26);
    final shoulder = Offset(cx, h * 0.38);
    final head = Offset(cx, h * 0.25);
    final elbow = Offset(cx + 6, h * 0.54);
    final angle = 1.2 - 2.1 * progress;
    final forearmLen = h * 0.18;
    final hand = Offset(
      elbow.dx + math.cos(angle) * forearmLen,
      elbow.dy + math.sin(angle) * forearmLen,
    );

    canvas.drawCircle(elbow, 15, glow);
    canvas.drawLine(Offset(cx, floorY), hip, limb);
    canvas.drawLine(hip, shoulder, limb);
    canvas.drawLine(shoulder, elbow, limb);
    canvas.drawLine(elbow, hand, accent);
    canvas.drawCircle(head, 9, limb);
    canvas.drawCircle(hand, 6, accent);
  }

  @override
  bool shouldRepaint(covariant _BiomechanicalGuidePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.archetype != archetype;
  }
}
