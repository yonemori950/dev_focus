import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/focus_record.dart';
import '../models/goal_settings.dart';
import '../services/notification_service.dart';
import '../services/record_service.dart';
import '../services/goal_service.dart';
import '../widgets/reward_overlay.dart';
import '../widgets/timer_widget.dart';
import '../widgets/weekly_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final RecordService _recordService = RecordService();
  final GoalService _goalService = GoalService();
  List<FocusRecord> _week = const [];
  List<FocusRecord> _prevWeek = const [];
  FocusRecord? _today;
  bool _showReward = false;
  GoalSettings _goal = GoalSettings.defaultMinutes();

  // Dynamic goal managed via GoalService

  @override
  void initState() {
    super.initState();
    NotificationService().initialize();
    _loadData();
  }

  Future<void> _loadData() async {
    final today = await _recordService.getToday();
    final week = await _recordService.getWeek();
    final prev = await _recordService.getPreviousWeek();
    final goal = await _goalService.load();
    setState(() {
      _today = today;
      _week = week;
      _prevWeek = prev;
      _goal = goal;
    });
  }

  Future<void> _onPomodoroCompleted(int minutes) async {
    await _loadData();
    final int total = _week.fold(0, (s, r) => s + r.focusedMinutes);
    final int goalMinutes = _goal.mode == GoalMode.minutes
        ? _goal.goalMinutes
        : _goal.goalPomodoros * 25; // approx per pomo to minutes for gating
    if (total >= goalMinutes && !_showReward) {
      setState(() => _showReward = true);
      final String goalText = _goal.mode == GoalMode.minutes
          ? _fmtMinutes(_goal.goalMinutes)
          : '${_goal.goalPomodoros}回';
      await NotificationService().showSimple(title: '目標達成', body: '今週の目標 $goalText 達成！');
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayText = _today == null
        ? '今日：--'
        : '今日：${_fmtMinutes(_today!.focusedMinutes)}（${_today!.pomodoroCount}ポモドーロ）';

    return Scaffold(
      appBar: AppBar(title: const Text('集中タイム')),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Timer section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('ポモドーロタイマー', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Divider(height: 8),
                        const SizedBox(height: 8),
                        TimerWidget(onWorkSessionCompleted: _onPomodoroCompleted),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Today summary
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(todayText, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 16),

                // Weekly chart + goal row
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _week.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              WeeklyChart(
                                week: _week,
                                previousWeek: _prevWeek,
                                weeklyGoalMinutes: _goal.mode == GoalMode.minutes
                                    ? _goal.goalMinutes
                                    : _goal.goalPomodoros * 25, // minutes
                                showSummary: true, // keep built-in summary visible
                              ),
                              const SizedBox(height: 8),
                              _buildGoalRow(context),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (_showReward)
            RewardOverlay(
              subtitle: _goal.mode == GoalMode.minutes
                  ? '今週の目標 ${_fmtMinutes(_goal.goalMinutes)} 達成！'
                  : '今週の目標 ${_goal.goalPomodoros}回 達成！',
              onFinished: () => setState(() => _showReward = false),
            ),
        ],
      ),
    );
  }

  String _fmtMinutes(int minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h${m}m';
  }

  Widget _buildGoalRow(BuildContext context) {
    final int totalMinutes = _week.fold(0, (s, r) => s + r.focusedMinutes);
    final int goalMinutes = _goal.mode == GoalMode.minutes ? _goal.goalMinutes : _goal.goalPomodoros * 25;
    final double rate = goalMinutes == 0 ? 0 : (totalMinutes / goalMinutes);
    final String goalText = _goal.mode == GoalMode.minutes
        ? '目標：${_fmtMinutes(goalMinutes)}'
        : '目標：${_goal.goalPomodoros}回';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(goalText),
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              onPressed: () => _showGoalEditDialog(context),
            ),
          ],
        ),
        Text('達成率：${(rate * 100).clamp(0, 999).toStringAsFixed(0)}%'),
      ],
    );
  }

  void _showGoalEditDialog(BuildContext context) {
    final TextEditingController minutesCtrl = TextEditingController(text: (_goal.goalMinutes / 60).round().toString());
    final TextEditingController pomoCtrl = TextEditingController(text: _goal.goalPomodoros.toString());
    showDialog(
      context: context,
      builder: (context) {
        return DefaultTabController(
          length: 2,
          initialIndex: _goal.mode == GoalMode.minutes ? 0 : 1,
          child: AlertDialog(
            title: const Text('週目標を設定'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TabBar(
                  tabs: [
                    Tab(text: '時間'),
                    Tab(text: 'ポモドーロ回数'),
                  ],
                ),
                SizedBox(
                  height: 100,
                  width: 280,
                  child: TabBarView(
                    children: [
                      TextField(
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '時間 (h) を入力'),
                        controller: minutesCtrl,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[0-9０-９.,．]')),
                        ],
                      ),
                      TextField(
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '回数を入力'),
                        controller: pomoCtrl,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[0-9０-９]')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final tabIndex = DefaultTabController.of(context).index;
                  if (tabIndex == 0) {
                    final int minutes = _parseHoursToMinutes(minutesCtrl.text, _goal.goalMinutes);
                    _goal = _goal.copyWith(mode: GoalMode.minutes, goalMinutes: minutes);
                  } else {
                    final int pomos = _parsePomodoros(pomoCtrl.text, _goal.goalPomodoros);
                    _goal = _goal.copyWith(mode: GoalMode.pomodoros, goalPomodoros: pomos);
                  }
                  await _goalService.save(_goal);
                  if (!mounted) return;
                  setState(() {});
                  Navigator.of(this.context).pop();
                },
                child: const Text('保存'),
              ),
            ],
          ),
        );
      },
    );
  }

  String _normalizeNumber(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final StringBuffer b = StringBuffer();
    for (int i = 0; i < trimmed.length; i++) {
      final int code = trimmed.codeUnitAt(i);
      // full-width digits ０..９
      if (code >= 0xFF10 && code <= 0xFF19) {
        b.writeCharCode(code - 0xFEE0); // convert to ASCII 0..9
        continue;
      }
      // full-width dot/comma to dot
      if (code == 0xFF0E /*．*/ || code == 0xFF0C /*，*/ || trimmed[i] == ',') {
        b.write('.');
        continue;
      }
      final String ch = trimmed[i];
      if ((ch.codeUnitAt(0) >= 0x30 && ch.codeUnitAt(0) <= 0x39) || ch == '.') {
        b.write(ch);
      }
    }
    return b.toString();
  }

  int _parseHoursToMinutes(String raw, int fallbackMinutes) {
    final String norm = _normalizeNumber(raw);
    if (norm.isEmpty) return fallbackMinutes;
    final double? hours = double.tryParse(norm);
    if (hours == null || hours <= 0) return fallbackMinutes;
    final int minutes = (hours * 60).round();
    return minutes;
  }

  int _parsePomodoros(String raw, int fallbackPomos) {
    final String norm = _normalizeNumber(raw);
    if (norm.isEmpty) return fallbackPomos;
    // prefer int; fallback to double->int
    final int? asInt = int.tryParse(norm);
    if (asInt != null && asInt >= 0) return asInt;
    final double? asDouble = double.tryParse(norm);
    if (asDouble == null || asDouble < 0) return fallbackPomos;
    return asDouble.round();
  }
}

