import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

class HabitState {
  final List<Habit> habits;
  final List<HabitLog> logs;
  final bool isLoading;

  const HabitState({
    this.habits = const [],
    this.logs = const [],
    this.isLoading = false,
  });

  HabitState copyWith({
    List<Habit>? habits,
    List<HabitLog>? logs,
    bool? isLoading,
  }) {
    return HabitState(
      habits: habits ?? this.habits,
      logs: logs ?? this.logs,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  int getStreak(String habitId) {
    final habitLogs = logs.where((l) => l.habitId == habitId && l.completed).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    if (habitLogs.isEmpty) return 0;
    int streak = 0;
    final today = DateTime.now();
    var checkDate = DateTime(today.year, today.month, today.day);
    for (final log in habitLogs) {
      final logDate = DateTime(log.date.year, log.date.month, log.date.day);
      if (logDate == checkDate) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else if (logDate == checkDate.subtract(const Duration(days: 1))) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  List<DateTime> getCompletedDates(String habitId) {
    return logs
      .where((l) => l.habitId == habitId && l.completed)
      .map((l) => DateTime(l.date.year, l.date.month, l.date.day))
      .toList();
  }

  bool isCompletedToday(String habitId) {
    final today = DateTime.now();
    return logs.any((l) =>
      l.habitId == habitId &&
      l.completed &&
      l.date.day == today.day &&
      l.date.month == today.month &&
      l.date.year == today.year
    );
  }
}

class HabitNotifier extends StateNotifier<HabitState> {
  HabitNotifier() : super(const HabitState()) {
    _load();
  }

  Isar get _db => IsarService.instance.db;

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    final habits = await _db.habits.where().filter().archivedEqualTo(false).findAll();
    final logs = await _db.habitLogs.where().findAll();
    state = state.copyWith(habits: habits, logs: logs, isLoading: false);
  }

  Future<void> addHabit(String name, {String frequency = 'daily', String? reminderTime}) async {
    final habit = Habit()
      ..name = name
      ..frequency = frequency
      ..reminderTime = reminderTime;
    await _db.writeTxn(() => _db.habits.put(habit));
    await _load();
  }

  Future<void> toggleHabit(Habit habit) async {
    final today = DateTime.now();
    final existingLog = await _db.habitLogs.where()
      .filter()
      .habitIdEqualTo(habit.localId)
      .dateEqualTo(today)
      .findFirst();

    if (existingLog != null) {
      await _db.writeTxn(() => _db.habitLogs.delete(existingLog.id));
    } else {
      final log = HabitLog()
        ..habitId = habit.localId
        ..date = today
        ..completed = true;
      await _db.writeTxn(() => _db.habitLogs.put(log));
    }
    await _load();
  }

  Future<void> toggleHabitWithNote(Habit habit, String note) async {
    final today = DateTime.now();
    final log = HabitLog()
      ..habitId = habit.localId
      ..date = today
      ..completed = true
      ..note = note;
    await _db.writeTxn(() => _db.habitLogs.put(log));
    await _load();
  }

  Future<void> recoverStreak(Habit habit) async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final existingLog = await _db.habitLogs.where()
      .filter()
      .habitIdEqualTo(habit.localId)
      .dateEqualTo(yesterday)
      .findFirst();

    if (existingLog == null) {
      final log = HabitLog()
        ..habitId = habit.localId
        ..date = yesterday
        ..completed = true
        ..note = 'Streak recovery';
      await _db.writeTxn(() => _db.habitLogs.put(log));
    }
    await _load();
  }

  Future<void> deleteHabit(Habit habit) async {
    await _db.writeTxn(() async {
      await _db.habitLogs.where().filter().habitIdEqualTo(habit.localId).deleteAll();
      await _db.habits.delete(habit.id);
    });
    await _load();
  }
}

final habitProvider = StateNotifierProvider<HabitNotifier, HabitState>((ref) {
  return HabitNotifier();
});
