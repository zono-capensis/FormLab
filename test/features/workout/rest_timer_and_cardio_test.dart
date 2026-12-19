import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/features/workout/domain/cardio_session.dart';
import 'package:formlab/features/workout/domain/rest_timer_controller.dart';

void main() {
  test('RestTimerController recalculates exact remaining time after background jump', () {
    var now = DateTime.utc(2026, 12, 18, 12, 0, 0);
    var completedCount = 0;

    final controller = RestTimerController(
      clock: () => now,
      onCompleted: () => completedCount++,
    );

    controller.start(seconds: 90, exerciseName: 'Press de banca');
    expect(controller.isRunning, isTrue);
    expect(controller.remainingSeconds, 90);

    // Simula app minimizada durante 40 segundos.
    now = now.add(const Duration(seconds: 40));
    controller.syncWithClock();
    expect(controller.remainingSeconds, 50);
    expect(completedCount, 0);

    // Ajustes +15s y -15s.
    controller.adjustSeconds(15);
    expect(controller.remainingSeconds, 65);
    controller.adjustSeconds(-15);
    expect(controller.remainingSeconds, 50);

    // Simula que el tiempo expiró mientras estaba en segundo plano.
    now = now.add(const Duration(seconds: 60));
    controller.syncWithClock();
    expect(controller.isRunning, isFalse);
    expect(controller.remainingSeconds, 0);
    expect(completedCount, 1);

    // Skip no debe disparar onCompleted.
    controller.start(seconds: 60);
    controller.skip();
    expect(controller.isRunning, isFalse);
    expect(completedCount, 1);

    controller.dispose();
  });

  test('CardioCalorieEstimator scales with incline, speed and duration', () {
    final flatWalk = CardioCalorieEstimator.estimate(
      type: CardioType.treadmill,
      durationMinutes: 30,
      speedKmh: 5.0,
      inclinePercent: 0,
    );
    final inclinedWalk = CardioCalorieEstimator.estimate(
      type: CardioType.treadmill,
      durationMinutes: 30,
      speedKmh: 5.0,
      inclinePercent: 10.0,
    );
    final longerWalk = CardioCalorieEstimator.estimate(
      type: CardioType.treadmill,
      durationMinutes: 60,
      speedKmh: 5.0,
      inclinePercent: 10.0,
    );

    expect(flatWalk, greaterThan(50));
    expect(inclinedWalk, greaterThan(flatWalk));
    expect(longerWalk, greaterThan(inclinedWalk));
  });
}
