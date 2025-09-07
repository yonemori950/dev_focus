import 'dart:convert';

/// Represents a daily focus record.
///
/// Stores ISO date (yyyy-MM-dd), total focused minutes, and completed pomodoros.
class FocusRecord {
  final String dateIso;
  final int focusedMinutes;
  final int pomodoroCount;

  const FocusRecord({
    required this.dateIso,
    required this.focusedMinutes,
    required this.pomodoroCount,
  });

  FocusRecord copyWith({
    String? dateIso,
    int? focusedMinutes,
    int? pomodoroCount,
  }) {
    return FocusRecord(
      dateIso: dateIso ?? this.dateIso,
      focusedMinutes: focusedMinutes ?? this.focusedMinutes,
      pomodoroCount: pomodoroCount ?? this.pomodoroCount,
    );
  }

  Map<String, dynamic> toMap() => {
        'date': dateIso,
        'focusedMinutes': focusedMinutes,
        'pomodoroCount': pomodoroCount,
      };

  String toJson() => jsonEncode(toMap());

  static FocusRecord fromMap(Map<String, dynamic> map) {
    return FocusRecord(
      dateIso: map['date'] as String,
      focusedMinutes: (map['focusedMinutes'] as num?)?.toInt() ?? 0,
      pomodoroCount: (map['pomodoroCount'] as num?)?.toInt() ?? 0,
    );
  }

  static FocusRecord fromJson(String json) {
    return fromMap(jsonDecode(json) as Map<String, dynamic>);
  }

  static FocusRecord emptyForDate(String dateIso) {
    return FocusRecord(dateIso: dateIso, focusedMinutes: 0, pomodoroCount: 0);
  }
}

