import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';

import '../services/notification_service.dart';
import '../services/record_service.dart';

/// Pomodoro timer widget with start/stop/reset and configurable durations.
class TimerWidget extends StatefulWidget {
  final int workMinutesDefault;
  final int breakMinutesDefault;
  final void Function(int minutes)? onWorkSessionCompleted;

  const TimerWidget({
    super.key,
    this.workMinutesDefault = 25,
    this.breakMinutesDefault = 5,
    this.onWorkSessionCompleted,
  });

  @override
  State<TimerWidget> createState() => _TimerWidgetState();
}

class _TimerWidgetState extends State<TimerWidget> with SingleTickerProviderStateMixin {
  final ValueNotifier<Duration> _remaining = ValueNotifier<Duration>(Duration.zero);
  final TextEditingController _workController = TextEditingController();
  final TextEditingController _breakController = TextEditingController();
  final RecordService _recordService = RecordService();
  Timer? _timer;
  bool _isRunning = false;
  bool _isWorkPhase = true; // true: work, false: break
  late int _workMinutes;
  late int _breakMinutes;

  @override
  void initState() {
    super.initState();
    _workMinutes = widget.workMinutesDefault;
    _breakMinutes = widget.breakMinutesDefault;
    _workController.text = _workMinutes.toString();
    _breakController.text = _breakMinutes.toString();
    _setPhase(isWork: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _remaining.dispose();
    _workController.dispose();
    _breakController.dispose();
    super.dispose();
  }

  void _setPhase({required bool isWork}) {
    _isWorkPhase = isWork;
    final minutes = isWork ? _workMinutes : _breakMinutes;
    _remaining.value = Duration(minutes: minutes);
    setState(() {});
  }

  void _start() {
    if (_isRunning) return;
    _timer?.cancel();
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      final next = _remaining.value - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _timer?.cancel();
        _isRunning = false;
        await _onPhaseComplete();
      } else {
        _remaining.value = next;
      }
    });
    setState(() {});
  }

  void _stop() {
    _timer?.cancel();
    _isRunning = false;
    setState(() {});
  }

  void _reset() {
    _stop();
    _setPhase(isWork: _isWorkPhase);
  }

  Future<void> _onPhaseComplete() async {
    // Vibrate and notify
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(duration: 300);
    }
    await NotificationService().showSimple(
      title: _isWorkPhase ? '作業時間が終了' : '休憩時間が終了',
      body: _isWorkPhase ? '休憩しましょう' : '次の作業を始めましょう',
    );

    if (_isWorkPhase) {
      // Record one pomodoro using configured work minutes
      await _recordService.addPomodoroForToday(minutesPerPomodoro: _workMinutes);
      widget.onWorkSessionCompleted?.call(_workMinutes);
    }

    // Switch phase
    _setPhase(isWork: !_isWorkPhase);
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    if (h > 0) {
      return '$h:$m:$s';
    }
    return '$m:$s';
  }

  void _applyDurations() {
    final work = int.tryParse(_workController.text.trim());
    final brk = int.tryParse(_breakController.text.trim());
    if (work != null && work > 0) _workMinutes = work;
    if (brk != null && brk > 0) _breakMinutes = brk;
    _setPhase(isWork: _isWorkPhase);
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final ButtonStyle simpleButtonStyle = ElevatedButton.styleFrom(
      backgroundColor: accent,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      padding: const EdgeInsets.symmetric(vertical: 14),
      textStyle: const TextStyle(fontSize: 16),
      elevation: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _MinutesField(label: '作業', controller: _workController),
            const SizedBox(width: 12),
            _MinutesField(label: '休憩', controller: _breakController),
            const SizedBox(width: 12),
            FilledButton(onPressed: _applyDurations, child: const Text('適用')),
          ],
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<Duration>(
          valueListenable: _remaining,
          builder: (context, value, _) {
            final int totalSeconds = (_isWorkPhase ? _workMinutes : _breakMinutes) * 60;
            final double progress = 1.0 - (value.inSeconds / totalSeconds).clamp(0, 1);
            return Column(
              children: [
                SizedBox(
                  width: 180,
                  height: 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        color: accent,
                        backgroundColor: Colors.white12,
                      ),
                      Text(
                        _format(value),
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(_isWorkPhase ? '作業中' : '休憩中', style: const TextStyle(fontSize: 14)),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: simpleButtonStyle,
                onPressed: _start,
                child: const Text('開始'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: simpleButtonStyle,
                onPressed: _stop,
                child: const Text('停止'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: simpleButtonStyle,
                onPressed: _reset,
                child: const Text('リセット'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MinutesField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _MinutesField({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

