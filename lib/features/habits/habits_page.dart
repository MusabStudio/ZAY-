import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/db/collections/models.dart';
import 'habit_provider.dart';

class HabitsPage extends ConsumerWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(habitProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          if (state.habits.isNotEmpty)
            TextButton(
              onPressed: () => _showRecoveryDialog(context, ref, state),
              child: const Text('Recover'),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.habits.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_fire_department, size: 64, color: Colors.orange.withValues(alpha: 0.4)),
                      const SizedBox(height: 16),
                      Text('No habits yet', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Tap + to create your first habit', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => Future.delayed(const Duration(milliseconds: 500)),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: state.habits.length,
                    itemBuilder: (context, index) {
                      final habit = state.habits[index];
                      final streak = state.getStreak(habit.localId);
                      final isDone = state.isCompletedToday(habit.localId);
                      return _HabitCard(
                        habit: habit,
                        streak: streak,
                        isDone: isDone,
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateHabitDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCreateHabitDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    String frequency = 'daily';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Habit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(hintText: 'Habit name'),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'daily', label: Text('Daily')),
                  ButtonSegment(value: 'weekly', label: Text('Weekly')),
                ],
                selected: {frequency},
                onSelectionChanged: (v) => setDialogState(() => frequency = v.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isNotEmpty) {
                  ref.read(habitProvider.notifier).addHabit(nameController.text.trim(), frequency: frequency);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRecoveryDialog(BuildContext context, WidgetRef ref, HabitState state) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Recover Streak'),
        children: state.habits.map((habit) => SimpleDialogOption(
          onPressed: () {
            ref.read(habitProvider.notifier).recoverStreak(habit);
            Navigator.pop(ctx);
          },
          child: Row(
            children: [
              Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
              const SizedBox(width: 12),
              Text(habit.name),
              const Spacer(),
              Text('${state.getStreak(habit.localId)} days', style: TextStyle(color: Colors.orange)),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  final Habit habit;
  final int streak;
  final bool isDone;

  const _HabitCard({
    required this.habit,
    required this.streak,
    required this.isDone,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final heatmapData = _buildHeatmapData(ref);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => _showCheckinDialog(context, ref),
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDone ? colorScheme.primary : colorScheme.outline,
                        width: 2,
                      ),
                      color: isDone ? colorScheme.primary : Colors.transparent,
                    ),
                    child: isDone
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    habit.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department, size: 14, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        '$streak',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _buildPopupMenu(context, ref),
              ],
            ),
            if (heatmapData.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 60,
                child: _HeatmapWidget(
                  completedDates: heatmapData,
                  colorScheme: colorScheme,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<DateTime> _buildHeatmapData(WidgetRef ref) {
    final state = ref.watch(habitProvider);
    return state.getCompletedDates(habit.localId);
  }

  void _showCheckinDialog(BuildContext context, WidgetRef ref) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(habit.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isDone ? 'Already done today!' : 'Check in as done?'),
            if (!isDone) ...[
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(hintText: 'Add a note (optional)'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          if (isDone)
            FilledButton(onPressed: () { ref.read(habitProvider.notifier).toggleHabit(habit); Navigator.pop(ctx); }, child: const Text('Undo'))
          else
            FilledButton(
              onPressed: () {
                if (noteController.text.trim().isNotEmpty) {
                  ref.read(habitProvider.notifier).toggleHabitWithNote(habit, noteController.text.trim());
                } else {
                  ref.read(habitProvider.notifier).toggleHabit(habit);
                }
                Navigator.pop(ctx);
              },
              child: const Text('Done'),
            ),
        ],
      ),
    );
  }

  Widget _buildPopupMenu(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18), SizedBox(width: 8), Text('Delete')])),
      ],
      onSelected: (v) {
        if (v == 'delete') {
          ref.read(habitProvider.notifier).deleteHabit(habit);
        }
      },
    );
  }
}

class _HeatmapWidget extends StatelessWidget {
  final List<DateTime> completedDates;
  final ColorScheme colorScheme;

  const _HeatmapWidget({required this.completedDates, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final days = List.generate(7, (i) => startOfWeek.add(Duration(days: i)));

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: days.map((day) {
        final isCompleted = completedDates.any((d) =>
          d.day == day.day && d.month == day.month && d.year == day.year
        );
        final isToday = day.day == today.day && day.month == today.month && day.year == today.year;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? colorScheme.primary
                    : isToday
                        ? colorScheme.primary.withValues(alpha: 0.15)
                        : Colors.transparent,
                border: isToday && !isCompleted ? Border.all(color: colorScheme.primary.withValues(alpha: 0.4)) : null,
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.w600 : null,
                    color: isCompleted ? Colors.white : null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
            ),
          ],
        );
      }).toList(),
    );
  }
}
