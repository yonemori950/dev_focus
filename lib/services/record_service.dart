import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/focus_record.dart';

/// Provides simple local persistence for daily focus records using SharedPreferences.
class RecordService {
  static const String _prefsKey = 'focus_records';
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  String todayIso() => _dateFormat.format(DateTime.now());

  Future<Map<String, FocusRecord>> _readAll() async {
    final prefs = await _prefs();
    final jsonString = prefs.getString(_prefsKey);
    if (jsonString == null || jsonString.isEmpty) return {};
    final Map<String, dynamic> decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, FocusRecord.fromMap(value as Map<String, dynamic>)));
  }

  Future<void> _writeAll(Map<String, FocusRecord> records) async {
    final prefs = await _prefs();
    final map = records.map((key, value) => MapEntry(key, value.toMap()));
    await prefs.setString(_prefsKey, jsonEncode(map));
  }

  Future<FocusRecord> getByDate(String dateIso) async {
    final all = await _readAll();
    return all[dateIso] ?? FocusRecord.emptyForDate(dateIso);
  }

  Future<FocusRecord> getToday() => getByDate(todayIso());

  Future<void> save(FocusRecord record) async {
    final all = await _readAll();
    all[record.dateIso] = record;
    await _writeAll(all);
  }

  Future<void> addPomodoroForToday({int minutesPerPomodoro = 25}) async {
    final date = todayIso();
    final current = await getByDate(date);
    final updated = current.copyWith(
      focusedMinutes: current.focusedMinutes + minutesPerPomodoro,
      pomodoroCount: current.pomodoroCount + 1,
    );
    await save(updated);
  }

  /// Returns a list of 7 records for the week starting Monday containing [date] (or today).
  Future<List<FocusRecord>> getWeek({DateTime? date}) async {
    final base = date ?? DateTime.now();
    // Calculate Monday of this week
    final int weekday = base.weekday; // 1 (Mon) .. 7 (Sun)
    final DateTime monday = base.subtract(Duration(days: weekday - 1));
    final Map<String, FocusRecord> all = await _readAll();
    final List<FocusRecord> result = [];
    for (int i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      final key = _dateFormat.format(d);
      result.add(all[key] ?? FocusRecord.emptyForDate(key));
    }
    return result;
  }

  /// Returns the previous week's 7 records for comparison.
  Future<List<FocusRecord>> getPreviousWeek({DateTime? date}) async {
    final base = date ?? DateTime.now();
    final prevWeekDate = base.subtract(const Duration(days: 7));
    return getWeek(date: prevWeekDate);
  }
}

