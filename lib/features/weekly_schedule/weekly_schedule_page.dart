import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'weekly_schedule_provider.dart';
import '../notes/note_provider.dart';

class WeeklySchedulePage extends ConsumerWidget {
  const WeeklySchedulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(weeklyScheduleProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Schedule'),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(weeklyScheduleProvider.notifier).generate(ref.read(noteProvider)),
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Generate'),
          ),
        ],
      ),
      body: schedule.isLoading
        ? const Center(child: CircularProgressIndicator())
        : !schedule.isGenerated
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_month, size: 64, color: colorScheme.primary.withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text('AI Time-Blocking', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('Generate a weekly schedule from your tasks', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => ref.read(weeklyScheduleProvider.notifier).generate(ref.read(noteProvider)),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Generate Schedule'),
                    ),
                  ],
                ),
              )
            : schedule.schedule.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.task_alt, size: 64, color: Colors.green.withValues(alpha: 0.4)),
                        const SizedBox(height: 16),
                        Text('No tasks to schedule', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text('Add tasks to your notes first', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: schedule.schedule.length,
                    itemBuilder: (context, index) {
                      final item = schedule.schedule[index];
                      final day = item['day'] as String? ?? 'Unknown';
                      final time = item['time'] as String? ?? '';
                      final title = item['taskTitle'] as String? ?? '';
                      final duration = item['duration'] as int? ?? 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getDayColor(day).withValues(alpha: 0.2),
                            child: Text(day.substring(0, 2), style: TextStyle(fontSize: 12, color: _getDayColor(day))),
                          ),
                          title: Text(title, style: const TextStyle(fontSize: 14)),
                          subtitle: Text('$time · ${duration}min'),
                        ),
                      );
                    },
                  ),
    );
  }

  Color _getDayColor(String day) {
    switch (day.toLowerCase()) {
      case 'monday': return Colors.blue;
      case 'tuesday': return Colors.green;
      case 'wednesday': return Colors.purple;
      case 'thursday': return Colors.orange;
      case 'friday': return Colors.teal;
      case 'saturday': return Colors.indigo;
      case 'sunday': return Colors.red;
      default: return Colors.grey;
    }
  }
}
