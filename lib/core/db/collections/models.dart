import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';

part 'models.g.dart';

const _uuid = Uuid();

@Collection()
class UserSettings {
  Id id = Isar.autoIncrement;
  late String userId;
  bool darkMode = false;
  int pomodoroWork = 25;
  int pomodoroShortBreak = 5;
  int pomodoroLongBreak = 15;
  int pomodoroInterval = 4;
  int waterGoal = 8;
  int waterInterval = 60;
  int cupSizeMl = 250;
  bool googleCalendarConnected = false;
  String? googleRefreshToken;
  String? quietHoursStart;
  String? quietHoursEnd;
  String wakeUpTime = '05:00';
  DateTime? lastSyncAt;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
}

@Collection()
class Category {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String name;
  int color = 0xFF6C5CE7;
  String icon = 'folder';
  String type = 'note';
  int sortOrder = 0;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
  bool synced = false;

  Category() { localId = _uuid.v4(); }
}

@Collection()
class Tag {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String name;
  int color = 0xFF6C5CE7;
  DateTime createdAt = DateTime.now();
  bool synced = false;

  Tag() { localId = _uuid.v4(); }
}

@Collection()
class ZayNote {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String title;
  String? icon;
  String? coverColor;
  bool isPinned = false;
  bool isArchived = false;
  bool isEncrypted = false;
  List<String> tags = [];
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
  DateTime? deletedAt;
  int version = 1;
  bool synced = false;

  ZayNote() { localId = _uuid.v4(); }
}

@Collection()
class Block {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String noteId;
  late String type; // text, heading1, heading2, heading3, task, event, reminder, timer, habit, divider, bulletList, numberedList, code, toggle, callout, image, voiceNote
  String content = '';
  String? metadata; // JSON with extra data like dueDate, priority, completed, etc.
  int sortOrder = 0;
  bool completed = false;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
  bool synced = false;

  Block() { localId = _uuid.v4(); }
}

@Collection()
class Habit {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String name;
  String? categoryId;
  String frequency = 'daily';
  List<int> daysOfWeek = [];
  String? reminderTime;
  int sortOrder = 0;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();
  bool archived = false;
  bool synced = false;

  Habit() { localId = _uuid.v4(); }
}

@Collection()
class HabitLog {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late String habitId;
  late DateTime date;
  bool completed = false;
  String? note;
  DateTime createdAt = DateTime.now();
  bool synced = false;

  HabitLog() { localId = _uuid.v4(); }
}

@Collection()
class PomodoroSession {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late DateTime date;
  int workDuration = 25;
  int breakDuration = 5;
  String? notes;
  String? taskId;
  DateTime createdAt = DateTime.now();
  bool synced = false;

  PomodoroSession() { localId = _uuid.v4(); }
}

@Collection()
class WaterLog {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late DateTime date;
  int cups = 0;
  int goal = 8;
  int cupSizeMl = 250;
  DateTime createdAt = DateTime.now();
  bool synced = false;

  WaterLog() { localId = _uuid.v4(); }
}

@Collection()
class DailyPlan {
  Id id = Isar.autoIncrement;
  late String localId;
  String? userId;
  late DateTime date;
  String? morningNote;
  String? eveningNote;
  List<String> top3Priorities = [];
  bool completed = false;
  DateTime createdAt = DateTime.now();
  bool synced = false;

  DailyPlan() { localId = _uuid.v4(); }
}

@Collection()
class NoteLink {
  Id id = Isar.autoIncrement;
  late String localId;
  late String sourceNoteId;
  late String targetNoteId;
  late String targetNoteTitle;
  DateTime createdAt = DateTime.now();

  NoteLink() { localId = _uuid.v4(); }
}
