import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../data/mobility_repository.dart';
import '../domain/mobility_routine.dart';

/// Reproductor paso a paso para micro-rutinas guiadas de movilidad postural.
class MobilityPlayerScreen extends StatefulWidget {
  const MobilityPlayerScreen({
    super.key,
    required this.routine,
    this.repository,
  });

  final MobilityRoutine routine;
  final MobilityRepository? repository;

  @override
  State<MobilityPlayerScreen> createState() => _MobilityPlayerScreenState();
}

class _MobilityPlayerScreenState extends State<MobilityPlayerScreen> {
  late final MobilityRepository _repository;
  Timer? _timer;

  int _currentStepIndex = 0;
  int _stepDurationSeconds = 0;
  int _remainingSeconds = 0;
  int _totalElapsedSeconds = 0;
  bool _isPaused = false;
  bool _isFinished = false;
  bool _notifiedSideSwitch = false;

  List<MobilityStep> get _steps => widget.routine.steps;
  MobilityStep get _currentStep => _steps[_currentStepIndex];

  double get _stepProgress {
    if (_stepDurationSeconds <= 0) {
      return 0;
    }
    return (_remainingSeconds / _stepDurationSeconds).clamp(0.0, 1.0);
  }

  double get _overallProgress {
    if (_steps.isEmpty) {
      return 0;
    }
    return (_currentStepIndex + (1.0 - _stepProgress)) / _steps.length;
  }

  bool get _isSecondSide {
    if (!_currentStep.sideAware || _stepDurationSeconds <= 0) {
      return false;
    }
    return _remainingSeconds <= (_stepDurationSeconds / 2).floor();
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MobilityRepository();
    if (_steps.isNotEmpty) {
      _loadStep(0);
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _loadStep(int index) {
    _currentStepIndex = index;
    _stepDurationSeconds = _steps[index].durationSeconds;
    _remainingSeconds = _stepDurationSeconds;
    _notifiedSideSwitch = false;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPaused || _isFinished || !mounted) {
        return;
      }
      _onTick();
    });
  }

  void _onTick() {
    if (_remainingSeconds > 1) {
      setState(() {
        _remainingSeconds--;
        _totalElapsedSeconds++;
      });
      if (_currentStep.sideAware && _isSecondSide && !_notifiedSideSwitch) {
        _notifiedSideSwitch = true;
        HapticFeedback.mediumImpact();
      }
      return;
    }

    setState(() {
      _remainingSeconds = 0;
      _totalElapsedSeconds++;
    });

    if (_currentStepIndex < _steps.length - 1) {
      HapticFeedback.lightImpact();
      setState(() {
        _loadStep(_currentStepIndex + 1);
      });
    } else {
      _completeRoutine();
    }
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
  }

  void _addFifteenSeconds() {
    if (_isFinished) {
      return;
    }
    setState(() {
      _remainingSeconds += 15;
      _stepDurationSeconds += 15;
    });
  }

  void _previousStep() {
    if (_currentStepIndex <= 0 || _isFinished) {
      return;
    }
    setState(() {
      _loadStep(_currentStepIndex - 1);
    });
  }

  void _nextStep() {
    if (_isFinished) {
      return;
    }
    if (_currentStepIndex < _steps.length - 1) {
      setState(() {
        _loadStep(_currentStepIndex + 1);
      });
    } else {
      _completeRoutine();
    }
  }

  Future<void> _completeRoutine() async {
    if (_isFinished) {
      return;
    }
    _isFinished = true;
    _timer?.cancel();
    HapticFeedback.heavyImpact();

    final loggedSeconds = _totalElapsedSeconds > 0
        ? _totalElapsedSeconds
        : widget.routine.totalDurationSeconds;

    await _repository.saveLog(
      MobilityLog(
        routineId: widget.routine.id,
        durationSeconds: loggedSeconds,
        completedAt: DateTime.now(),
      ),
    );

    if (!mounted) {
      return;
    }

    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).extension<FormLabColors>()!;
        return AlertDialog(
          title: Row(
            children: <Widget>[
              Icon(
                Icons.check_circle_outline_rounded,
                color: colors.readinessGreen,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(l10n.mobilityPlayerDoneTitle)),
            ],
          ),
          content: Text(
            l10n.mobilityPlayerDoneBody(
              widget.routine.name,
              _steps.length,
              _formatTime(loggedSeconds),
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonContinue),
            ),
          ],
        );
      },
    );

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  static String _formatTime(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = safe ~/ 60;
    final seconds = safe % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = theme.extension<FormLabColors>()!;

    if (_steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.routine.name)),
        body: Center(
          child: Text(l10n.mobilityPlayerNoSteps),
        ),
      );
    }

    final step = _currentStep;
    final nextStep = _currentStepIndex + 1 < _steps.length
        ? _steps[_currentStepIndex + 1]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routine.name),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: StatusPill(
                label: '${_currentStepIndex + 1} / ${_steps.length}',
                color: colors.mobilityAccent,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          LinearProgressIndicator(
            value: _overallProgress.clamp(0.0, 1.0),
            minHeight: 4,
            color: colors.mobilityAccent,
            backgroundColor: colorScheme.surfaceContainerHigh,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              children: <Widget>[
                Center(
                  child: SizedBox(
                    width: 190,
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: _stepProgress,
                            strokeWidth: 10,
                            color: colors.mobilityAccent,
                            backgroundColor: colorScheme.surfaceContainerHigh,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              _formatTime(_remainingSeconds),
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isPaused
                                  ? l10n.mobilityPlayerPaused
                                  : l10n.mobilityPlayerRunning,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _isPaused
                                    ? colors.readinessYellow
                                    : colors.mobilityAccent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (step.sideAware)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StatusPill(
                        label: _isSecondSide
                            ? l10n.mobilityPlayerRightSide
                            : l10n.mobilityPlayerLeftSide,
                        color: colors.mobilityAccent,
                        icon: Icons.swap_horiz_rounded,
                      ),
                    ),
                  ),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        step.title,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        step.instruction,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (nextStep != null) ...<Widget>[
                  const SizedBox(height: 14),
                  SectionCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.skip_next_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.mobilityPlayerNextLabel(nextStep.title),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${nextStep.durationSeconds}s',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _currentStepIndex > 0 ? _previousStep : null,
                    icon: const Icon(Icons.skip_previous_rounded, size: 18),
                    label: Text(l10n.mobilityPlayerPrev),
                  ),
                  FilledButton.icon(
                    onPressed: _togglePause,
                    icon: Icon(
                      _isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    label: Text(
                      _isPaused
                          ? l10n.mobilityPlayerResume
                          : l10n.mobilityPlayerPause,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _addFifteenSeconds,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('+15s'),
                  ),
                  IconButton.filledTonal(
                    tooltip: _currentStepIndex == _steps.length - 1
                        ? l10n.mobilityPlayerFinishTooltip
                        : l10n.mobilityPlayerNextTooltip,
                    onPressed: _nextStep,
                    icon: Icon(
                      _currentStepIndex == _steps.length - 1
                          ? Icons.check_rounded
                          : Icons.skip_next_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
