import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/wear_sync_payload.dart';

void main() {
  runApp(const FormLabWearApp());
}

/// Companion UI minimalista para Wear OS (compatible con pantallas redondas).
class FormLabWearApp extends StatelessWidget {
  const FormLabWearApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FormLab Wear',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF2DD4BF),
          secondary: Color(0xFF38BDF8),
          surface: Color(0xFF0B0F14),
        ),
      ),
      home: const WearWorkoutScreen(),
    );
  }
}

class WearWorkoutScreen extends StatefulWidget {
  const WearWorkoutScreen({super.key});

  @override
  State<WearWorkoutScreen> createState() => _WearWorkoutScreenState();
}

class _WearWorkoutScreenState extends State<WearWorkoutScreen> {
  static const MethodChannel _wearChannel = MethodChannel(
    'com.zonocapensis.formlab/wear_sync',
  );

  late List<WearExerciseItem> _exercises;
  String _sessionTitle = 'FormLab Watch';
  int _currentIndex = 0;
  bool _isFinished = false;

  Timer? _restTicker;
  DateTime? _restEndsAt;
  int _restRemainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _exercises = <WearExerciseItem>[
      const WearExerciseItem(
        exerciseId: 'barbell_bench_press',
        name: 'Bench Press',
        targetSets: 4,
        completedSets: 0,
        targetReps: '8-10',
        weightKg: 62.5,
        restSeconds: 90,
      ),
      const WearExerciseItem(
        exerciseId: 'seated_cable_row',
        name: 'Cable Row',
        targetSets: 3,
        completedSets: 0,
        targetReps: '10-12',
        weightKg: 50.0,
        restSeconds: 75,
      ),
      const WearExerciseItem(
        exerciseId: 'forearm_plank',
        name: 'Plank',
        targetSets: 3,
        completedSets: 0,
        targetReps: '45s',
        weightKg: 0.0,
        restSeconds: 60,
      ),
    ];
    _attachNativeBridge();
  }

  Future<void> _attachNativeBridge() async {
    _wearChannel.setMethodCallHandler((call) async {
      if (call.method == 'onActiveWorkoutReceived' &&
          call.arguments is String) {
        _applyIncomingWorkout(call.arguments as String);
      }
    });
    try {
      final pending = await _wearChannel.invokeMethod<String>(
        'getPendingWorkoutPayload',
      );
      if (pending != null && pending.isNotEmpty) {
        _applyIncomingWorkout(pending);
      }
    } on MissingPluginException {
      // Standalone mode in emulator or without native Wear bridge.
    }
  }

  void _applyIncomingWorkout(String rawJson) {
    try {
      final incoming = WearSyncPayload.fromJsonString(rawJson);
      if (incoming.exercises.isEmpty || !mounted) {
        return;
      }
      setState(() {
        _sessionTitle = incoming.sessionTitle;
        _exercises = List<WearExerciseItem>.from(incoming.exercises);
        _currentIndex = incoming.currentExerciseIndex.clamp(
          0,
          _exercises.length - 1,
        );
        _isFinished = incoming.isFinished;
      });
    } catch (_) {
      // Ignore malformed payloads safely.
    }
  }

  @override
  void dispose() {
    _wearChannel.setMethodCallHandler(null);
    _restTicker?.cancel();
    super.dispose();
  }

  WearExerciseItem get _currentExercise => _exercises[_currentIndex];

  void _startRestTimer(int seconds) {
    _restTicker?.cancel();
    _restEndsAt = DateTime.now().add(Duration(seconds: seconds));
    setState(() => _restRemainingSeconds = seconds);

    _restTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final endsAt = _restEndsAt;
      if (endsAt == null) {
        return;
      }
      final left = endsAt.difference(DateTime.now()).inSeconds;
      if (left <= 0) {
        _restTicker?.cancel();
        _restEndsAt = null;
        HapticFeedback.heavyImpact();
        if (mounted) {
          setState(() => _restRemainingSeconds = 0);
        }
      } else if (mounted) {
        setState(() => _restRemainingSeconds = left);
      }
    });
  }

  void _adjustRest(int deltaSeconds) {
    final endsAt = _restEndsAt;
    if (endsAt == null) {
      return;
    }
    final nextEnd = endsAt.add(Duration(seconds: deltaSeconds));
    final nextLeft = nextEnd.difference(DateTime.now()).inSeconds;
    if (nextLeft <= 0) {
      _skipRest();
      return;
    }
    _restEndsAt = nextEnd;
    setState(() => _restRemainingSeconds = nextLeft);
  }

  void _skipRest() {
    _restTicker?.cancel();
    _restEndsAt = null;
    setState(() => _restRemainingSeconds = 0);
  }

  Future<void> _completeOneSet() async {
    HapticFeedback.mediumImpact();
    final updated = _currentExercise.copyWith(
      completedSets: _currentExercise.completedSets + 1,
    );
    setState(() {
      _exercises[_currentIndex] = updated;
    });
    _startRestTimer(updated.restSeconds);
    final reps = int.tryParse(
          RegExp(r'\d+').firstMatch(updated.targetReps)?.group(0) ?? '',
        ) ??
        10;
    await _emitSyncToPhone(
      action: 'complete_set',
      completedSet: <String, Object?>{
        'exerciseId': updated.exerciseId,
        'setNumber': updated.completedSets,
        'weightKg': updated.weightKg,
        'reps': reps,
        'completedAt': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _nextExercise() async {
    HapticFeedback.selectionClick();
    _skipRest();
    if (_currentIndex + 1 < _exercises.length) {
      setState(() => _currentIndex++);
      await _emitSyncToPhone(action: 'next_exercise');
    } else {
      await _finishWorkout();
    }
  }

  Future<void> _finishWorkout() async {
    HapticFeedback.heavyImpact();
    _skipRest();
    setState(() => _isFinished = true);
    await _emitSyncToPhone(action: 'finish_session');
  }

  Future<void> _emitSyncToPhone({
    required String action,
    Map<String, Object?>? completedSet,
  }) async {
    final payload = WearSyncPayload(
      sessionTitle: _sessionTitle,
      currentExerciseIndex: _currentIndex,
      exercises: _exercises,
      updatedAt: DateTime.now().toUtc(),
      isFinished: _isFinished,
    );
    final eventJson = jsonEncode(<String, Object?>{
      'action': action,
      'completedSet': ?completedSet,
      'state': payload.toJsonMap(),
    });
    try {
      await _wearChannel.invokeMethod<void>(
        'syncFromWatch',
        <String, Object?>{
          'path': '/formlab/watch_event',
          'payload': eventJson,
        },
      );
    } on MissingPluginException {
      // Modo standalone en emulador o sin puente nativo activo.
    }
  }

  String _formatClock(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final totalCompleted = _exercises.fold<int>(
      0,
      (sum, item) => sum + item.completedSets,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            // Safe inset for round Galaxy Watch bezels
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: _isFinished
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_rounded,
                        color: colorScheme.primary,
                        size: 36,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Session Saved',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$totalCompleted sets synced',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '${_currentIndex + 1}/${_exercises.length}',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currentExercise.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_currentExercise.weightKg > 0 ? '${_currentExercise.weightKg} kg · ' : ''}'
                        '${_currentExercise.completedSets}/${_currentExercise.targetSets} sets',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_restRemainingSeconds > 0) ...<Widget>[
                        Text(
                          _formatClock(_restRemainingSeconds),
                          style: TextStyle(
                            color: colorScheme.secondary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            _MiniWatchChip(
                              label: '-15s',
                              onTap: () => _adjustRest(-15),
                            ),
                            const SizedBox(width: 6),
                            _MiniWatchChip(
                              label: 'Skip',
                              onTap: _skipRest,
                            ),
                            const SizedBox(width: 6),
                            _MiniWatchChip(
                              label: '+15s',
                              onTap: () => _adjustRest(15),
                            ),
                          ],
                        ),
                      ] else
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: FilledButton(
                            onPressed: _completeOneSet,
                            child: const Text(
                              '+1 Set',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          TextButton(
                            onPressed: _nextExercise,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            child: Text(
                              _currentIndex + 1 < _exercises.length
                                  ? 'Next'
                                  : 'Finish',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          if (_currentIndex + 1 < _exercises.length)
                            TextButton(
                              onPressed: _finishWorkout,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                'Finish',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _MiniWatchChip extends StatelessWidget {
  const _MiniWatchChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1A222E),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
