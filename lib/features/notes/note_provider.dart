import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../core/db/isar_service.dart';
import '../../core/db/collections/models.dart';

class NoteState {
  final List<ZayNote> notes;
  final List<Block> blocks;
  final String? currentNoteId;
  final bool isLoading;

  const NoteState({
    this.notes = const [],
    this.blocks = const [],
    this.currentNoteId,
    this.isLoading = false,
  });

  NoteState copyWith({
    List<ZayNote>? notes,
    List<Block>? blocks,
    String? currentNoteId,
    bool? isLoading,
  }) {
    return NoteState(
      notes: notes ?? this.notes,
      blocks: blocks ?? this.blocks,
      currentNoteId: currentNoteId ?? this.currentNoteId,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  List<Block> get currentBlocks {
    if (currentNoteId == null) return [];
    final result = blocks.where((b) => b.noteId == currentNoteId).toList();
    result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }

  List<Block> get allTasks => blocks.where((b) => b.type == 'task').toList();
  List<Block> get allEvents => blocks.where((b) => b.type == 'event').toList();
  List<Block> get allReminders => blocks.where((b) => b.type == 'reminder').toList();
}

class NoteNotifier extends StateNotifier<NoteState> {
  NoteNotifier() : super(const NoteState()) {
    _load();
  }

  Isar get _db => IsarService.instance.db;

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    final notes = await _db.zayNotes.where().filter().isArchivedEqualTo(false).sortByCreatedAtDesc().findAll();
    final blocks = await _db.blocks.where().findAll();
    state = state.copyWith(notes: notes, blocks: blocks, isLoading: false);
  }

  Future<ZayNote> createNote({String title = 'Untitled', String? icon, String? coverColor}) async {
    final note = ZayNote()
      ..title = title
      ..icon = icon
      ..coverColor = coverColor;
    await _db.writeTxn(() => _db.zayNotes.put(note));
    await _load();
    state = state.copyWith(currentNoteId: note.localId);
    return note;
  }

  Future<void> openNote(String noteId) async {
    state = state.copyWith(currentNoteId: noteId);
  }

  Future<void> closeNote() async {
    state = state.copyWith(currentNoteId: null);
  }

  Future<void> updateNote(ZayNote note) async {
    note.updatedAt = DateTime.now();
    note.version = note.version + 1;
    note.synced = false;
    await _db.writeTxn(() => _db.zayNotes.put(note));
    await _load();
  }

  Future<void> archiveNote(ZayNote note) async {
    note.isArchived = true;
    note.deletedAt = DateTime.now();
    await _db.writeTxn(() => _db.zayNotes.put(note));
    await _load();
  }

  Future<void> deleteNote(ZayNote note) async {
    await _db.writeTxn(() async {
      await _db.blocks.where().filter().noteIdEqualTo(note.localId).deleteAll();
      await _db.zayNotes.delete(note.id);
    });
    state = state.copyWith(currentNoteId: null);
    await _load();
  }

  Future<Block> addBlock({
    required String noteId,
    required String type,
    String content = '',
    String? metadata,
    int? afterSortOrder,
  }) async {
    final blocks = state.blocks.where((b) => b.noteId == noteId).toList();
    final maxOrder = blocks.isEmpty ? 0 : blocks.map((b) => b.sortOrder).reduce((a, b) => a > b ? a : b);

    final block = Block()
      ..noteId = noteId
      ..type = type
      ..content = content
      ..metadata = metadata
      ..sortOrder = afterSortOrder != null ? afterSortOrder + 1 : maxOrder + 1;
    await _db.writeTxn(() => _db.blocks.put(block));
    await _load();
    return block;
  }

  Future<void> updateBlock(Block block) async {
    block.updatedAt = DateTime.now();
    block.synced = false;
    await _db.writeTxn(() => _db.blocks.put(block));
    await _load();
  }

  Future<void> deleteBlock(Block block) async {
    await _db.writeTxn(() => _db.blocks.delete(block.id));
    await _load();
  }

  Future<void> reorderBlocks(String noteId, int oldIndex, int newIndex) async {
    final noteBlocks = state.blocks.where((b) => b.noteId == noteId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    if (oldIndex < 0 || oldIndex >= noteBlocks.length || newIndex < 0 || newIndex >= noteBlocks.length) return;

    final moved = noteBlocks.removeAt(oldIndex);
    noteBlocks.insert(newIndex, moved);

    await _db.writeTxn(() async {
      for (var i = 0; i < noteBlocks.length; i++) {
        noteBlocks[i].sortOrder = i;
        await _db.blocks.put(noteBlocks[i]);
      }
    });
    await _load();
  }

  Future<void> toggleBlockComplete(Block block) async {
    block.completed = !block.completed;
    block.updatedAt = DateTime.now();
    await _db.writeTxn(() => _db.blocks.put(block));
    await _load();
  }
}

final noteProvider = StateNotifierProvider<NoteNotifier, NoteState>((ref) {
  return NoteNotifier();
});
