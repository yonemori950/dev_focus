enum GoalMode { minutes, pomodoros }

class GoalSettings {
  final GoalMode mode;
  final int goalMinutes; // when mode == minutes
  final int goalPomodoros; // when mode == pomodoros

  const GoalSettings({
    required this.mode,
    required this.goalMinutes,
    required this.goalPomodoros,
  });

  factory GoalSettings.defaultMinutes() => const GoalSettings(
        mode: GoalMode.minutes,
        goalMinutes: 15 * 60,
        goalPomodoros: 0,
      );

  GoalSettings copyWith({GoalMode? mode, int? goalMinutes, int? goalPomodoros}) {
    return GoalSettings(
      mode: mode ?? this.mode,
      goalMinutes: goalMinutes ?? this.goalMinutes,
      goalPomodoros: goalPomodoros ?? this.goalPomodoros,
    );
  }
}

