import 'package:flutter_test/flutter_test.dart';
import 'package:teamproj/services/timer_service.dart';

void main() {
  late TimerService timerService;

  // Set up the timer service in test mode before each test
  setUp(() {
    TimerService.configureForTest(); // Disables vibration and sound
    timerService = TimerService();
  });

  // ------------------------------------------------------------
  // Test: Reset restores timer to initial value and stops timer
  // ------------------------------------------------------------
  test('TimerService reset resets remainingTime to initialDuration', () {
    timerService.setTime(Duration(seconds: 10));
    timerService.start();     // Start timer
    timerService.reset();     // Reset timer

    expect(timerService.remainingTime, equals(timerService.initialDuration));
    expect(timerService.isRunning, isFalse);
  });

  // ------------------------------------------------------------
  // Test: setTime properly sets both initial and remaining times
  // ------------------------------------------------------------
  test('TimerService setTime sets both initial and remaining time', () {
    final duration = Duration(minutes: 1);
    timerService.setTime(duration);

    expect(timerService.initialDuration, equals(duration));
    expect(timerService.remainingTime, equals(duration));
  });

  // ------------------------------------------------------------
  // Test: pause stops the countdown and retains the current value
  // ------------------------------------------------------------
  test('TimerService pause stops the timer and retains time', () async {
    timerService.setTime(Duration(seconds: 3));
    timerService.start();

    await Future.delayed(const Duration(seconds: 1));
    timerService.pause(); // Pause after 1 second

    final remaining = timerService.remainingTime.inSeconds;
    expect(timerService.isRunning, isFalse);
    expect(remaining, greaterThan(0)); // Some time should remain
  });

  // ------------------------------------------------------------
  // Test: start does nothing if already running or time is zero
  // ------------------------------------------------------------
  test('TimerService start does not run if already running or zero', () {
    timerService.setTime(Duration.zero); // Invalid start condition
    timerService.start();
    expect(timerService.isRunning, isFalse);

    timerService.setTime(Duration(seconds: 5));
    timerService.start(); // Valid start
    expect(timerService.isRunning, isTrue);

    timerService.start(); // Should not restart if already running
    expect(timerService.isRunning, isTrue);
  });
}
