import 'package:isar/isar.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

class BacklinkService {
  static final BacklinkService _instance = BacklinkService._();
  factory BacklinkService() => _instance;
  BacklinkService._();

  Isar get _db => IsarService.instance.db;

  static final RegExp _linkPattern = RegExp(r'\[\[([^\]]+)\]\]');

  List<String> extractLinks(String content) {
    return _linkPattern.allMatches(content).map((m) => m.group(1)!).toList();
  }

  Future<void> updateLinksForBlock(Block block) async {
    await _db.writeTxn(() => _db.noteLinks.where().filter().sourceNoteIdEqualTo(block.noteId).deleteAll());

    final links = extractLinks(block.content);
    for (final title in links) {
      final target = await _db.zayNotes.where().filter().titleEqualTo(title).findFirst();
      if (target != null) {
        final link = NoteLink()
          ..sourceNoteId = block.noteId
          ..targetNoteId = target.localId
          ..targetNoteTitle = title;
        await _db.noteLinks.put(link);
      }
    }
  }

  Future<List<NoteLink>> getBacklinks(String noteId) async {
    return await _db.noteLinks.where().filter().targetNoteIdEqualTo(noteId).findAll();
  }

  Future<List<NoteLink>> getOutgoingLinks(String noteId) async {
    return await _db.noteLinks.where().filter().sourceNoteIdEqualTo(noteId).findAll();
  }
}
