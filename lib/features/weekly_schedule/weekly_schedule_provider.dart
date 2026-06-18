import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ai/groq_service.dart';
import '../notes/note_provider.dart';

class WeeklyScheduleState {
  final List<Map<String, dynamic>> schedule;
  final bool isLoading;
  final bool isGenerated;

  const WeeklyScheduleState({this.schedule = const [], this.isLoading = false, this.isGenerated = false});
}

class WeeklyScheduleNotifier extends StateNotifier<WeeklyScheduleState> {
  WeeklyScheduleNotifier() : super(const WeeklyScheduleState());

  Future<void> generate(NoteState noteState) async {
    state = const WeeklyScheduleState(isLoading: true);

    final tasks = noteState.allTasks
      .where((t) => !t.completed)
      .map((t) => {
        'title': t.content,
        'dueDate': t.metadata,
      })
      .toList();

    if (tasks.isEmpty) {
      state = const WeeklyScheduleState(schedule: [], isGenerated: true);
      return;
    }

    final result = await GroqService().suggestWeeklySchedule(tasks.cast<Map<String, dynamic>>());
    state = WeeklyScheduleState(schedule: result, isGenerated: true);
  }
}

final weeklyScheduleProvider = StateNotifierProvider<WeeklyScheduleNotifier, WeeklyScheduleState>((ref) {
  return WeeklyScheduleNotifier();
});
