import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal_settings.dart';

class GoalService {
  static const String _keyMode = 'goal_mode'; // 'minutes' or 'pomodoros'
  static const String _keyMinutes = 'goal_minutes';
  static const String _keyPomodoros = 'goal_pomodoros';

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<GoalSettings> load() async {
    final prefs = await _prefs();
    final String modeStr = prefs.getString(_keyMode) ?? 'minutes';
    final int minutes = prefs.getInt(_keyMinutes) ?? 15 * 60;
    final int pomo = prefs.getInt(_keyPomodoros) ?? 0;
    final GoalMode mode = modeStr == 'pomodoros' ? GoalMode.pomodoros : GoalMode.minutes;
    return GoalSettings(mode: mode, goalMinutes: minutes, goalPomodoros: pomo);
  }

  Future<void> save(GoalSettings settings) async {
    final prefs = await _prefs();
    await prefs.setString(_keyMode, settings.mode == GoalMode.pomodoros ? 'pomodoros' : 'minutes');
    await prefs.setInt(_keyMinutes, settings.goalMinutes);
    await prefs.setInt(_keyPomodoros, settings.goalPomodoros);
  }
}

