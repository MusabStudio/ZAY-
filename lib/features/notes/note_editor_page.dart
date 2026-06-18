import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/db/collections/models.dart';
import '../../core/db/collections/block_types.dart';
import 'note_provider.dart';
import 'block_widgets/block_widget.dart';
import 'block_widgets/slash_menu.dart';
import 'backlink_service.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  final ZayNote note;
  const NoteEditorPage({super.key, required this.note});

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late TextEditingController _titleController;
  bool _isEditingTitle = false;
  final _scrollController = ScrollController();
  List<NoteLink> _backlinks = [];
  bool _showBacklinks = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    ref.read(noteProvider.notifier).openNote(widget.note.localId);
    _loadBacklinks();
  }

  void _loadBacklinks() async {
    final links = await BacklinkService().getBacklinks(widget.note.localId);
    if (mounted) setState(() => _backlinks = links);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(noteProvider);
    final blocks = state.currentBlocks;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: GestureDetector(
                onTap: () => _focusLastBlock(),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: blocks.length + 2,
                  itemBuilder: (context, index) {
                    if (index < blocks.length) {
                      return _buildBlock(blocks[index], index);
                    }
                    if (index == blocks.length) {
                      return _buildNewBlockInput();
                    }
                    return _buildBacklinksSection();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              ref.read(noteProvider.notifier).closeNote();
              Navigator.pop(context);
            },
          ),
          Expanded(
            child: _isEditingTitle
                ? TextField(
                    controller: _titleController,
                    autofocus: true,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(border: InputBorder.none),
                    onSubmitted: (_) => _saveTitle(),
                    onTapOutside: (_) => _saveTitle(),
                  )
                : GestureDetector(
                    onTap: () => setState(() => _isEditingTitle = true),
                    child: Text(
                      widget.note.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showNoteMenu(),
          ),
        ],
      ),
    );
  }

  Widget _buildBacklinksSection() {
    if (_backlinks.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _showBacklinks = !_showBacklinks),
            child: Row(
              children: [
                Icon(_showBacklinks ? Icons.expand_less : Icons.expand_more, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Icon(Icons.link, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text('${_backlinks.length} backlink${_backlinks.length > 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          if (_showBacklinks) ...[
            const SizedBox(height: 8),
            ..._backlinks.map((link) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '← ${link.targetNoteTitle}',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary),
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildBlock(Block block, int index) {
    return Dismissible(
      key: ValueKey(block.localId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        ref.read(noteProvider.notifier).deleteBlock(block);
      },
      child: BlockWidget(
        block: block,
        isEditing: true,
        onContentChanged: (v) async {
          block.content = v;
          await ref.read(noteProvider.notifier).updateBlock(block);
          await BacklinkService().updateLinksForBlock(block);
          _loadBacklinks();
        },
        onDelete: () => ref.read(noteProvider.notifier).deleteBlock(block),
        onToggleComplete: () => ref.read(noteProvider.notifier).toggleBlockComplete(block),
        onSlashTrigger: () => _showSlashMenu(block, index),
      ),
    );
  }

  Widget _buildNewBlockInput() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 4),
            child: Icon(Icons.add_circle_outline, size: 16, color: Colors.grey.shade400),
          ),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                hintText: 'Type / for blocks...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              ),
              style: Theme.of(context).textTheme.bodyMedium,
              onChanged: (v) {
                if (v.endsWith('/')) {
                  _showSlashMenu(null, -1);
                }
              },
              onSubmitted: (v) async {
                if (v.isNotEmpty && !v.endsWith('/')) {
                  final block = await ref.read(noteProvider.notifier).addBlock(
                    noteId: widget.note.localId,
                    type: 'text',
                    content: v,
                  );
                  await BacklinkService().updateLinksForBlock(block);
                }
              },
              textInputAction: TextInputAction.newline,
            ),
          ),
        ],
      ),
    );
  }

  void _showSlashMenu(Block? block, int index) {
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    SlashMenu.show(context, Offset(100, 200), (selectedType) {
      if (block != null) {
        block.type = selectedType.name;
        if (selectedType == BlockType.task) {
          block.content = block.content.replaceAll('/${selectedType.name}', '').trim();
        }
        ref.read(noteProvider.notifier).updateBlock(block);
      } else {
        ref.read(noteProvider.notifier).addBlock(
          noteId: widget.note.localId,
          type: selectedType.name,
          content: '',
        ).then((block) => BacklinkService().updateLinksForBlock(block));
      }
    });
  }

  void _focusLastBlock() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _saveTitle() {
    setState(() => _isEditingTitle = false);
    if (_titleController.text.trim().isNotEmpty) {
      widget.note.title = _titleController.text.trim();
      ref.read(noteProvider.notifier).updateNote(widget.note);
    }
  }

  void _showNoteMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: const Text('Archive'),
              onTap: () {
                ref.read(noteProvider.notifier).archiveNote(widget.note);
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                ref.read(noteProvider.notifier).deleteNote(widget.note);
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
