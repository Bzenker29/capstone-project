import 'package:flutter/material.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'package:teamproj/widgets/bottom_navigation_bar.dart';
import 'settings_screen.dart';
import 'time_picker_field.dart';
import 'package:teamproj/services/timer_service.dart'; // new
import 'package:percent_indicator/percent_indicator.dart'; // new

class TimerScreen extends StatefulWidget {
  const TimerScreen({Key? key}) : super(key: key);

  @override
  _TimerScreenState createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  int _hours = 0;
  int _minutes = 0;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final service = TimerService();
    service.onTick = () => setState(() {});
    service.onComplete = _showCompletionDialog;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _startTimer() => TimerService().start();

  void _pauseTimer() => TimerService().pause();

  void _resetTimer() {
  final service = TimerService();
  service.reset();
  service.setTime(Duration.zero); // Set remaining time to zero
  setState(() {
    _hours = 0;
    _minutes = 0;
    _seconds = 0;
  });
}


  void _setTimer() {
    final duration =
        Duration(hours: _hours, minutes: _minutes, seconds: _seconds);
    TimerService().setTime(duration);
    setState(() {});
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🎉 Great Work! 🎉'),
        content: const Text(
          'You stayed productive. Keep up the amazing effort!',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final service = TimerService();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      service.pause();
    }
    if (state == AppLifecycleState.resumed &&
        service.remainingTime.inSeconds > 0) {
      service.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = TimerService();
    final remaining = service.remainingTime;
    final formattedTime =
        '${remaining.inHours.toString().padLeft(2, '0')}:${(remaining.inMinutes % 60).toString().padLeft(2, '0')}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';

    final isRunning = service.isRunning;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : const Color(0xFFF2F2F2),
      appBar: AppBar(
        automaticallyImplyLeading: false, // Removes the back button
        title: Text(
          'Focus Timer',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.lightBlue
            : Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Timer Display
            // Timer Display with Circular Progress
            CircularPercentIndicator(
              radius: 120.0,
              lineWidth: 14.0,
              animation: true, // Always true
              animateFromLastPercent:
                  true, // <— THIS fixes the jump/reset behavior
              percent: TimerService().initialDuration.inSeconds > 0
                  ? (1 -
                      TimerService().remainingTime.inSeconds /
                          TimerService().initialDuration.inSeconds)
                  : 0.0,
              center: Text(
                formattedTime,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
              circularStrokeCap: CircularStrokeCap.round,
              progressColor: Colors.greenAccent,
              backgroundColor: Colors.grey.shade300,
            ),

            const SizedBox(height: 20),

            // Time Input Fields
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TimePickerField(
                  label: 'H',
                  value: _hours,
                  onChanged: (value) {
                    setState(() {
                      _hours = int.tryParse(value) ?? 0;
                    });
                    _setTimer();
                  },
                ),
                const SizedBox(width: 8),
                TimePickerField(
                  label: 'M',
                  value: _minutes,
                  onChanged: (value) {
                    setState(() {
                      _minutes = int.tryParse(value) ?? 0;
                    });
                    _setTimer();
                  },
                ),
                const SizedBox(width: 8),
                TimePickerField(
                  label: 'S',
                  value: _seconds,
                  onChanged: (value) {
                    setState(() {
                      _seconds = int.tryParse(value) ?? 0;
                    });
                    _setTimer();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Control Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                onPressed: isRunning ? _pauseTimer : _startTimer,
                icon: Icon(
                  isRunning ? Icons.pause : Icons.play_arrow,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
                label: Text(
                  isRunning ? 'Pause' : 'Start',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).brightness == Brightness.dark
                      ? Colors.lightBlue
                      : Colors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),

                const SizedBox(width: 10),
                ElevatedButton.icon(
              onPressed: _resetTimer,
              icon: Icon(
                Icons.refresh,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
              label: Text(
                'Reset',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),

              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNavigationBar(currentIndex: 3),
    );
  }
}
