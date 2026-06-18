import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

class DailyPlanState {
  final DailyPlan? todayPlan;
  final bool isLoading;

  const DailyPlanState({this.todayPlan, this.isLoading = false});
}

class DailyPlanNotifier extends StateNotifier<DailyPlanState> {
  DailyPlanNotifier() : super(const DailyPlanState()) {
    _loadToday();
  }

  Isar get _db => IsarService.instance.db;

  Future<void> _loadToday() async {
    state = DailyPlanState(isLoading: true);
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final plan = await _db.dailyPlans.where().filter().dateEqualTo(startOfDay).findFirst();
    state = DailyPlanState(todayPlan: plan, isLoading: false);
  }

  Future<DailyPlan> getOrCreateToday() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    var plan = await _db.dailyPlans.where().filter().dateEqualTo(startOfDay).findFirst();
    if (plan == null) {
      plan = DailyPlan()
        ..date = startOfDay
        ..top3Priorities = [];
      await _db.writeTxn(() => _db.dailyPlans.put(plan!));
    }
    state = DailyPlanState(todayPlan: plan);
    return plan;
  }

  Future<void> updateMorningNote(String note) async {
    final plan = await getOrCreateToday();
    plan.morningNote = note;
    await _db.writeTxn(() => _db.dailyPlans.put(plan));
    state = DailyPlanState(todayPlan: plan);
  }

  Future<void> updateEveningNote(String note) async {
    final plan = await getOrCreateToday();
    plan.eveningNote = note;
    await _db.writeTxn(() => _db.dailyPlans.put(plan));
    state = DailyPlanState(todayPlan: plan);
  }

  Future<void> setPriorities(List<String> priorities) async {
    final plan = await getOrCreateToday();
    plan.top3Priorities = priorities;
    await _db.writeTxn(() => _db.dailyPlans.put(plan));
    state = DailyPlanState(todayPlan: plan);
  }

  Future<void> markCompleted() async {
    final plan = await getOrCreateToday();
    plan.completed = true;
    await _db.writeTxn(() => _db.dailyPlans.put(plan));
    state = DailyPlanState(todayPlan: plan);
  }
}

final dailyPlanProvider = StateNotifierProvider<DailyPlanNotifier, DailyPlanState>((ref) {
  return DailyPlanNotifier();
});
