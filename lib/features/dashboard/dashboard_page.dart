import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/env/env_config.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/db/collections/models.dart';
import '../../features/notes/note_provider.dart';
import '../../features/notes/note_editor_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/daily_plan/daily_plan_provider.dart';
import '../../features/daily_plan/daily_plan_page.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final noteState = ref.watch(noteProvider);
    final planState = ref.watch(dailyPlanProvider);
    final colorScheme = Theme.of(context).colorScheme;

    if (!auth.isLoggedIn) {
      return const LoginPage();
    }

    final wakeUpTime = EnvConfig().wakeUpTime;
    final hour = int.tryParse(wakeUpTime.split(':')[0]) ?? 5;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';
    final todayTasks = noteState.allTasks.where((t) => !t.completed).toList();
    final todayEvents = noteState.allEvents;
    final pinnedNotes = noteState.notes.where((n) => n.isPinned).take(3).toList();

    final needsPlanning = planState.todayPlan == null && hour >= int.tryParse(wakeUpTime.split(':')[0])!;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, colorScheme, greeting, auth.email ?? ''),
              const SizedBox(height: 24),
              if (needsPlanning) _buildPlanPrompt(context, colorScheme),
              if (needsPlanning) const SizedBox(height: 16),
              _buildQuickAdd(context, ref, colorScheme),
              const SizedBox(height: 24),
              _buildDailyPriorities(context, ref, colorScheme),
              const SizedBox(height: 24),
              _buildTodaySummary(context, colorScheme, todayTasks, todayEvents),
              const SizedBox(height: 24),
              if (pinnedNotes.isNotEmpty) _buildPinnedNotes(context, ref, colorScheme, pinnedNotes),
              const SizedBox(height: 24),
              _buildQuickStats(context, colorScheme, noteState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme, String greeting, String email) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [colorScheme.primary, colorScheme.primary.withValues(alpha: 0.7)],
            ),
          ),
          child: const Center(
            child: Text('Z', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic)),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting,',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            Text(
              email.split('@')[0],
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildPlanPrompt(BuildContext context, ColorScheme colorScheme) {
    return Card(
      color: colorScheme.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyPlanPage()));
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.wb_sunny, color: colorScheme.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Plan Your Day', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('Set your priorities and morning intention', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 14, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAdd(BuildContext context, WidgetRef ref, ColorScheme colorScheme) {
    final controller = TextEditingController();

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Icon(Icons.add_circle_outline, color: colorScheme.primary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Quick add: "Buy milk tomorrow /task"',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onSubmitted: (v) {
                  if (v.isNotEmpty) {
                    _handleQuickAdd(context, ref, v);
                    controller.clear();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleQuickAdd(BuildContext context, WidgetRef ref, String text) async {
    String type = 'text';
    String content = text;
    if (text.contains('/task')) {
      type = 'task';
      content = text.replaceAll('/task', '').trim();
    } else if (text.contains('/event')) {
      type = 'event';
      content = text.replaceAll('/event', '').trim();
    } else if (text.contains('/reminder')) {
      type = 'reminder';
      content = text.replaceAll('/reminder', '').trim();
    }

    final note = await ref.read(noteProvider.notifier).createNote(title: 'Quick Add');
    await ref.read(noteProvider.notifier).addBlock(
      noteId: note.localId,
      type: type,
      content: content,
    );

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
      );
    }
  }

  Widget _buildDailyPriorities(BuildContext context, WidgetRef ref, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag, size: 18, color: Colors.orange),
                const SizedBox(width: 8),
                Text('Today\'s Top 3', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.edit, size: 14),
                  label: const Text('Set', style: TextStyle(fontSize: 12)),
                  onPressed: () => _showPrioritiesDialog(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _priorityItem(context, '1. Complete project report', false),
            _priorityItem(context, '2. Study physics chapter 5', false),
            _priorityItem(context, '3. Buy groceries', true),
          ],
        ),
      ),
    );
  }

  Widget _priorityItem(BuildContext context, String text, bool done) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: done ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(
            fontSize: 13,
            decoration: done ? TextDecoration.lineThrough : null,
            color: done ? Colors.grey : null,
          )),
        ],
      ),
    );
  }

  void _showPrioritiesDialog(BuildContext context, WidgetRef ref) {
    final controllers = [
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Today\'s Priorities'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: controllers[i],
              decoration: InputDecoration(hintText: 'Priority ${i + 1}'),
            ),
          )),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Save')),
        ],
      ),
    );
  }

  Widget _buildTodaySummary(BuildContext context, ColorScheme colorScheme, List<Block> tasks, List<Block> events) {
    final dueTasks = tasks.length;
    final dueEvents = events.length;

    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.checklist, color: colorScheme.primary, size: 28),
                  const SizedBox(height: 8),
                  Text('$dueTasks', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Tasks', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.event, color: Colors.orange, size: 28),
                  const SizedBox(height: 8),
                  Text('$dueEvents', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Events', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.local_fire_department, color: Colors.orange, size: 28),
                  const SizedBox(height: 8),
                  Text('12', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Streak', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinnedNotes(BuildContext context, WidgetRef ref, ColorScheme colorScheme, List<ZayNote> notes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pinned', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...notes.map((note) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Icon(Icons.push_pin, size: 16, color: colorScheme.primary),
            title: Text(note.title, style: const TextStyle(fontSize: 14)),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
              );
            },
          ),
        )),
      ],
    );
  }

  Widget _buildQuickStats(BuildContext context, ColorScheme colorScheme, NoteState noteState) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem(context, '${noteState.notes.length}', 'Notes', Icons.note),
            _statItem(context, '${noteState.allTasks.where((t) => !t.completed).length}', 'Open', Icons.checklist),
            _statItem(context, '${noteState.allTasks.where((t) => t.completed).length}', 'Done', Icons.check_circle),
          ],
        ),
      ),
    );
  }

  Widget _statItem(BuildContext context, String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.7)),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
