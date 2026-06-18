import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

enum TimerStatus { idle, running, paused, breakTime }

class TimerState {
  final TimerStatus status;
  final int workDuration;
  final int breakDuration;
  final int longBreakDuration;
  final int longBreakInterval;
  final int elapsedSeconds;
  final int sessionsCompleted;
  final int dailyTargetMinutes;
  final List<PomodoroSession> sessions;
  final bool isLoading;

  const TimerState({
    this.status = TimerStatus.idle,
    this.workDuration = 25,
    this.breakDuration = 5,
    this.longBreakDuration = 15,
    this.longBreakInterval = 4,
    this.elapsedSeconds = 0,
    this.sessionsCompleted = 0,
    this.dailyTargetMinutes = 240,
    this.sessions = const [],
    this.isLoading = false,
  });

  TimerState copyWith({
    TimerStatus? status,
    int? workDuration,
    int? breakDuration,
    int? longBreakDuration,
    int? longBreakInterval,
    int? elapsedSeconds,
    int? sessionsCompleted,
    int? dailyTargetMinutes,
    List<PomodoroSession>? sessions,
    bool? isLoading,
  }) {
    return TimerState(
      status: status ?? this.status,
      workDuration: workDuration ?? this.workDuration,
      breakDuration: breakDuration ?? this.breakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      longBreakInterval: longBreakInterval ?? this.longBreakInterval,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      sessionsCompleted: sessionsCompleted ?? this.sessionsCompleted,
      dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
      sessions: sessions ?? this.sessions,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  int get totalSeconds {
    if (status == TimerStatus.breakTime) {
      return (sessionsCompleted % longBreakInterval == 0)
          ? longBreakDuration * 60
          : breakDuration * 60;
    }
    return workDuration * 60;
  }

  int get remainingSeconds => totalSeconds - elapsedSeconds;
  int get minutes => remainingSeconds ~/ 60;
  int get seconds => remainingSeconds % 60;
  String get display => '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  double get progress => totalSeconds > 0 ? elapsedSeconds / totalSeconds : 0;
}

class TimerNotifier extends StateNotifier<TimerState> {
  Timer? _timer;

  TimerNotifier() : super(const TimerState()) {
    _load();
  }

  Isar get _db => IsarService.instance.db;

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    final settings = await _db.userSettings.where().findFirst();
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = DateTime(today.year, today.month, today.day + 1);
    final todaySessions = await _db.pomodoroSessions.where()
      .filter()
      .dateBetween(todayStart, todayEnd)
      .findAll();

    state = state.copyWith(
      workDuration: settings?.pomodoroWork ?? 25,
      breakDuration: settings?.pomodoroShortBreak ?? 5,
      longBreakDuration: settings?.pomodoroLongBreak ?? 15,
      longBreakInterval: settings?.pomodoroInterval ?? 4,
      dailyTargetMinutes: 240,
      sessions: todaySessions,
      sessionsCompleted: todaySessions.length,
      isLoading: false,
    );
  }

  void startTimer() {
    if (state.status == TimerStatus.idle || state.status == TimerStatus.breakTime) {
      _timer?.cancel();
      state = state.copyWith(
        status: TimerStatus.running,
        elapsedSeconds: 0,
      );
      _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    }
  }

  void pauseTimer() {
    if (state.status == TimerStatus.running) {
      _timer?.cancel();
      state = state.copyWith(status: TimerStatus.paused);
    }
  }

  void resumeTimer() {
    if (state.status == TimerStatus.paused) {
      _timer = Timer.periodic(const Duration(seconds: 1), _tick);
      state = state.copyWith(status: TimerStatus.running);
    }
  }

  void resetTimer() {
    _timer?.cancel();
    state = state.copyWith(
      status: TimerStatus.idle,
      elapsedSeconds: 0,
    );
  }

  void _tick(Timer timer) {
    final newElapsed = state.elapsedSeconds + 1;
    if (newElapsed >= state.totalSeconds) {
      _timer?.cancel();
      _completeSession();
    } else {
      state = state.copyWith(elapsedSeconds: newElapsed);
    }
  }

  Future<void> _completeSession() async {
    final isBreak = state.status == TimerStatus.breakTime;
    if (!isBreak) {
      final session = PomodoroSession()
        ..date = DateTime.now()
        ..workDuration = state.workDuration
        ..breakDuration = state.breakDuration;
      await _db.writeTxn(() => _db.pomodoroSessions.put(session));
    }

    final newSessionsCompleted = isBreak ? state.sessionsCompleted : state.sessionsCompleted + 1;

    state = state.copyWith(
      status: TimerStatus.breakTime,
      sessionsCompleted: newSessionsCompleted,
      elapsedSeconds: 0,
    );
  }

  void skipBreak() {
    state = state.copyWith(
      status: TimerStatus.idle,
      elapsedSeconds: 0,
    );
  }

  void updateSettings({
    int? workDuration,
    int? breakDuration,
    int? longBreakDuration,
    int? longBreakInterval,
    int? dailyTargetMinutes,
  }) async {
    state = state.copyWith(
      workDuration: workDuration ?? state.workDuration,
      breakDuration: breakDuration ?? state.breakDuration,
      longBreakDuration: longBreakDuration ?? state.longBreakDuration,
      longBreakInterval: longBreakInterval ?? state.longBreakInterval,
      dailyTargetMinutes: dailyTargetMinutes ?? state.dailyTargetMinutes,
    );
    await _db.writeTxn(() async {
      final settings = (await _db.userSettings.where().findFirst()) ?? UserSettings();
      settings.pomodoroWork = state.workDuration;
      settings.pomodoroShortBreak = state.breakDuration;
      settings.pomodoroLongBreak = state.longBreakDuration;
      settings.pomodoroInterval = state.longBreakInterval;
      await _db.userSettings.put(settings);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>((ref) {
  return TimerNotifier();
});
