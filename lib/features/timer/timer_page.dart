import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'timer_provider.dart';

class TimerPage extends ConsumerWidget {
  const TimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(timerProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Timer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showSettingsDialog(context, ref, state),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              state.status == TimerStatus.breakTime ? 'Break Time' : 'Focus Time',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: state.status == TimerStatus.breakTime
                    ? Colors.green
                    : colorScheme.primary,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: state.progress,
                      strokeWidth: 8,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(
                        state.status == TimerStatus.breakTime
                            ? Colors.green
                            : colorScheme.primary,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.display,
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.sessionsCompleted} sessions today',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            _buildControls(context, ref, state),
            const SizedBox(height: 32),
            _buildDailyProgress(context, state),
            if (state.sessions.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildSessionHistory(context, state),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildControls(BuildContext context, WidgetRef ref, TimerState state) {
    switch (state.status) {
      case TimerStatus.idle:
      case TimerStatus.breakTime:
        return FilledButton.icon(
          onPressed: () => ref.read(timerProvider.notifier).startTimer(),
          icon: const Icon(Icons.play_arrow),
          label: Text(state.status == TimerStatus.breakTime ? 'Start Break' : 'Start Focus'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            textStyle: const TextStyle(fontSize: 16),
          ),
        );
      case TimerStatus.running:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: () => ref.read(timerProvider.notifier).pauseTimer(),
              icon: const Icon(Icons.pause),
              label: const Text('Pause'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => ref.read(timerProvider.notifier).resetTimer(),
              icon: const Icon(Icons.stop),
              label: const Text('Stop'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        );
      case TimerStatus.paused:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              onPressed: () => ref.read(timerProvider.notifier).resumeTimer(),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => ref.read(timerProvider.notifier).resetTimer(),
              icon: const Icon(Icons.stop),
              label: const Text('Stop'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        );
    }
  }

  Widget _buildDailyProgress(BuildContext context, TimerState state) {
    final colorScheme = Theme.of(context).colorScheme;
    final todayMinutes = state.sessions.fold<int>(0, (sum, s) => sum + s.workDuration);
    final progress = state.dailyTargetMinutes > 0 ? todayMinutes / state.dailyTargetMinutes : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Daily Goal', style: Theme.of(context).textTheme.bodySmall),
              Text('${todayMinutes}m / ${state.dailyTargetMinutes}m',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionHistory(BuildContext context, TimerState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Today\'s Sessions', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...state.sessions.reversed.take(5).map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(Icons.check_circle, size: 14, color: Colors.green),
                const SizedBox(width: 8),
                Text('${s.workDuration} min focus', style: Theme.of(context).textTheme.bodySmall),
                const Spacer(),
                Text(
                  '${s.date.hour.toString().padLeft(2, '0')}:${s.date.minute.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context, WidgetRef ref, TimerState state) {
    int work = state.workDuration;
    int breakDur = state.breakDuration;
    int longBreak = state.longBreakDuration;
    int interval = state.longBreakInterval;
    int dailyGoal = state.dailyTargetMinutes;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Timer Settings'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSettingRow('Work (min)', work, (v) => setDialogState(() => work = v)),
                _buildSettingRow('Break (min)', breakDur, (v) => setDialogState(() => breakDur = v)),
                _buildSettingRow('Long Break (min)', longBreak, (v) => setDialogState(() => longBreak = v)),
                _buildSettingRow('Long Break Interval', interval, (v) => setDialogState(() => interval = v)),
                _buildSettingRow('Daily Goal (min)', dailyGoal, (v) => setDialogState(() => dailyGoal = v)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                ref.read(timerProvider.notifier).updateSettings(
                  workDuration: work,
                  breakDuration: breakDur,
                  longBreakDuration: longBreak,
                  longBreakInterval: interval,
                  dailyTargetMinutes: dailyGoal,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingRow(String label, int value, void Function(int) onChange) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: value > 1 ? () => onChange(value - 1) : null,
              ),
              Text('$value', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => onChange(value + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
