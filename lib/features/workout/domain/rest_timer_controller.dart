import 'dart:async';

import 'package:flutter/foundation.dart';

/// Controlador de temporizador de descanso basado en timestamp exacto (`_endAt`).
///
/// Resiliente ante minimización o suspensión de la app: al reanudar, recalcula
/// el tiempo restante comparando `_endAt` con el reloj actual en lugar de
/// acumular ticks perdidos de un `Timer.periodic`.
class RestTimerController extends ChangeNotifier {
  RestTimerController({
    DateTime Function()? clock,
    this.onCompleted,
    this.onScheduleChanged,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final VoidCallback? onCompleted;

  /// Invocado con el timestamp de finalización (`endAt`) al iniciar/ajustar,
  /// o con `null` al cancelar/finalizar el descanso (para notificaciones locales).
  final void Function(DateTime? endAt, String? exerciseName)? onScheduleChanged;

  Timer? _ticker;
  DateTime? _endAt;
  int _initialSeconds = 0;
  int _remainingSeconds = 0;
  String? _exerciseName;

  bool get isRunning => _endAt != null && _remainingSeconds > 0;
  int get remainingSeconds => _remainingSeconds;
  int get initialSeconds => _initialSeconds;
  DateTime? get endAt => _endAt;
  String? get exerciseName => _exerciseName;

  double get progress {
    if (_initialSeconds <= 0 || !isRunning) {
      return 0;
    }
    return (_remainingSeconds / _initialSeconds).clamp(0.0, 1.0);
  }

  /// Inicia o reinicia el descanso usando el timestamp objetivo de finalización.
  void start({
    required int seconds,
    String? exerciseName,
  }) {
    if (seconds <= 0) {
      skip();
      return;
    }
    _initialSeconds = seconds;
    _remainingSeconds = seconds;
    _exerciseName = exerciseName;
    _endAt = _clock().add(Duration(seconds: seconds));

    _startTicker();
    onScheduleChanged?.call(_endAt, _exerciseName);
    notifyListeners();
  }

  /// Ajusta el descanso activo (`-15s` / `+15s`) desplazando `_endAt`.
  void adjustSeconds(int deltaSeconds) {
    final target = _endAt;
    if (target == null) {
      return;
    }
    final shifted = target.add(Duration(seconds: deltaSeconds));
    final now = _clock();
    final remainingMs = shifted.difference(now).inMilliseconds;

    if (remainingMs <= 0) {
      _completeTimer();
      return;
    }

    _endAt = shifted;
    _remainingSeconds = (remainingMs / 1000).ceil();
    if (_remainingSeconds > _initialSeconds) {
      _initialSeconds = _remainingSeconds;
    }
    onScheduleChanged?.call(_endAt, _exerciseName);
    notifyListeners();
  }

  /// Cancela/omite el temporizador sin disparar alerta de finalización.
  void skip() {
    _ticker?.cancel();
    _ticker = null;
    _endAt = null;
    _remainingSeconds = 0;
    _initialSeconds = 0;
    _exerciseName = null;
    onScheduleChanged?.call(null, null);
    notifyListeners();
  }

  /// Sincroniza el tiempo restante con el reloj actual (ideal al volver del segundo plano).
  void syncWithClock() {
    final target = _endAt;
    if (target == null) {
      return;
    }
    final remainingMs = target.difference(_clock()).inMilliseconds;
    if (remainingMs <= 0) {
      _completeTimer();
      return;
    }
    final nextSeconds = (remainingMs / 1000).ceil();
    if (nextSeconds != _remainingSeconds) {
      _remainingSeconds = nextSeconds;
      notifyListeners();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => syncWithClock(),
    );
  }

  void _completeTimer() {
    _ticker?.cancel();
    _ticker = null;
    _endAt = null;
    _remainingSeconds = 0;
    _initialSeconds = 0;
    _exerciseName = null;
    onScheduleChanged?.call(null, null);
    notifyListeners();
    onCompleted?.call();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
