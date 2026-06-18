import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'daily_plan_provider.dart';

class DailyPlanPage extends ConsumerStatefulWidget {
  const DailyPlanPage({super.key});

  @override
  ConsumerState<DailyPlanPage> createState() => _DailyPlanPageState();
}

class _DailyPlanPageState extends ConsumerState<DailyPlanPage> {
  final _morningCtrl = TextEditingController();
  final _eveningCtrl = TextEditingController();
  final _priorityCtrls = List.generate(3, (_) => TextEditingController());
  bool _isMorning = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final plan = ref.read(dailyPlanProvider).todayPlan;
      if (plan != null) {
        _morningCtrl.text = plan.morningNote ?? '';
        _eveningCtrl.text = plan.eveningNote ?? '';
        for (var i = 0; i < plan.top3Priorities.length && i < 3; i++) {
          _priorityCtrls[i].text = plan.top3Priorities[i];
        }
      }
    });
  }

  @override
  void dispose() {
    _morningCtrl.dispose();
    _eveningCtrl.dispose();
    for (final c in _priorityCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dailyPlanProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isMorning ? 'Morning Plan' : 'Evening Review'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _isMorning = !_isMorning),
            child: Text(_isMorning ? 'Evening Review' : 'Morning Plan'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _isMorning ? _buildMorningView(colorScheme, state) : _buildEveningView(colorScheme, state),
      ),
    );
  }

  Widget _buildMorningView(ColorScheme colorScheme, DailyPlanState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Plan your day',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Set your top 3 priorities and a morning intention.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Text('Top 3 Priorities', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...List.generate(3, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextField(
            controller: _priorityCtrls[i],
            decoration: InputDecoration(
              labelText: 'Priority ${i + 1}',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        )),
        const SizedBox(height: 20),
        Text('Morning Note', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _morningCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'What do you want to focus on today?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _saveMorning,
          icon: const Icon(Icons.check),
          label: const Text('Save Plan'),
        ),
      ],
    );
  }

  Widget _buildEveningView(ColorScheme colorScheme, DailyPlanState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Evening Review',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Reflect on your day.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Text('Evening Note', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _eveningCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'How did your day go? What went well? What could improve?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _saveEvening,
          icon: const Icon(Icons.check),
          label: const Text('Save Review'),
        ),
        const SizedBox(height: 12),
        if (state.todayPlan?.completed == true)
          Chip(
            avatar: const Icon(Icons.check_circle, size: 16),
            label: const Text('Day completed!'),
            backgroundColor: Colors.green.withValues(alpha: 0.1),
          )
        else
          OutlinedButton.icon(
            onPressed: _markCompleted,
            icon: const Icon(Icons.celebration),
            label: const Text('Mark Day as Complete'),
          ),
      ],
    );
  }

  void _saveMorning() async {
    final notifier = ref.read(dailyPlanProvider.notifier);
    await notifier.setPriorities(_priorityCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList());
    await notifier.updateMorningNote(_morningCtrl.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plan saved!')));
  }

  void _saveEvening() async {
    await ref.read(dailyPlanProvider.notifier).updateEveningNote(_eveningCtrl.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review saved!')));
  }

  void _markCompleted() async {
    await ref.read(dailyPlanProvider.notifier).markCompleted();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Day marked complete!')));
    Navigator.pop(context);
  }
}
