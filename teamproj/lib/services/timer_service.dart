import 'dart:async';
import 'package:vibration/vibration.dart';
import 'package:audioplayers/audioplayers.dart';

class TimerService {
  static final TimerService _instance = TimerService._internal();
  static bool _isTestMode = false; // initialize test mode before singleton

  factory TimerService() => _instance;

  TimerService._internal() {
    if (!_isTestMode) {
      _player = AudioPlayer();
    }
  }

  static void configureForTest() {
    _isTestMode = true;
  }

  Duration remainingTime = Duration.zero;
  Duration initialDuration = Duration.zero;
  bool isRunning = false;
  Timer? _timer;
  AudioPlayer? _player;

  void Function()? onTick;
  void Function()? onComplete;

  void start() {
    if (isRunning || remainingTime.inSeconds <= 0) return;
    isRunning = true;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingTime.inSeconds > 0) {
        remainingTime -= const Duration(seconds: 1);
        onTick?.call();
      } else {
        timer.cancel();
        isRunning = false;
        _handleCompletion();
      }
    });
  }

  void pause() {
    if (!isRunning) return;
    _timer?.cancel();
    isRunning = false;
    onTick?.call();
  }

  void reset() {
    _timer?.cancel();
    remainingTime = initialDuration;
    isRunning = false;
    onTick?.call();
  }

  void setTime(Duration duration) {
    initialDuration = duration;
    remainingTime = duration;
    isRunning = false;
    _timer?.cancel();
    onTick?.call();
  }

  Future<void> _handleCompletion() async {
    if (_isTestMode) {
      onComplete?.call();
      return;
    }

    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 1000);
    }

    await _player?.play(AssetSource('sounds/timer_done.wav'));
    onComplete?.call();
  }
}
