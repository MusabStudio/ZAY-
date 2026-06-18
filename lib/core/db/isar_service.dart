import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'collections/models.dart';

class IsarService {
  late Isar _isar;
  static IsarService? _instance;

  IsarService._();

  static IsarService get instance {
    _instance ??= IsarService._();
    return _instance!;
  }

  Isar get db => _isar;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [
        UserSettingsSchema,
        CategorySchema,
        TagSchema,
        ZayNoteSchema,
        BlockSchema,
        HabitSchema,
        HabitLogSchema,
        PomodoroSessionSchema,
        WaterLogSchema,
        DailyPlanSchema,
        NoteLinkSchema,
      ],
      directory: dir.path,
      inspector: true,
    );
  }

  Future<void> close() async {
    await _isar.close();
  }
}
