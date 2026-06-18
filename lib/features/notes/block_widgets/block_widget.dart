import 'package:flutter/material.dart';
import '../../../core/db/collections/block_types.dart';
import '../../../core/db/collections/models.dart';

class BlockWidget extends StatefulWidget {
  final Block block;
  final bool isEditing;
  final VoidCallback? onTap;
  final ValueChanged<String>? onContentChanged;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onSlashTrigger;

  const BlockWidget({
    super.key,
    required this.block,
    this.isEditing = false,
    this.onTap,
    this.onContentChanged,
    this.onDelete,
    this.onToggleComplete,
    this.onSlashTrigger,
  });

  @override
  State<BlockWidget> createState() => _BlockWidgetState();
}

class _BlockWidgetState extends State<BlockWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.block.content);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && !widget.isEditing) {
        widget.onTap?.call();
      }
    });
  }

  @override
  void didUpdateWidget(BlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.block.content != widget.block.content) {
      _controller.text = widget.block.content;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = BlockType.values.firstWhere(
      (t) => t.name == widget.block.type,
      orElse: () => BlockType.text,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDragHandle(type),
          Expanded(child: _buildContent(type)),
          if (widget.isEditing)
            IconButton(
              icon: Icon(Icons.close, size: 16, color: Theme.of(context).colorScheme.error),
              onPressed: widget.onDelete,
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }

  Widget _buildDragHandle(BlockType type) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 4),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Icon(
          _getTypeIcon(type),
          size: 16,
          color: widget.block.completed ? Colors.green : Colors.grey,
        ),
      ),
    );
  }

  IconData _getTypeIcon(BlockType type) {
    switch (type) {
      case BlockType.task: return widget.block.completed ? Icons.check_circle : Icons.radio_button_unchecked;
      case BlockType.event: return Icons.event;
      case BlockType.reminder: return Icons.notifications;
      case BlockType.timer: return Icons.timer;
      case BlockType.habit: return Icons.local_fire_department;
      case BlockType.divider: return Icons.horizontal_rule;
      case BlockType.bulletList: return Icons.circle;
      case BlockType.numberedList: return Icons.looks_one;
      case BlockType.code: return Icons.code;
      case BlockType.toggle: return Icons.unfold_more;
      case BlockType.callout: return Icons.campaign;
      case BlockType.image: return Icons.image;
      case BlockType.voiceNote: return Icons.mic;
      case BlockType.heading1: return Icons.looks_one;
      case BlockType.heading2: return Icons.looks_two;
      case BlockType.heading3: return Icons.looks_3;
      default: return Icons.text_fields;
    }
  }

  Widget _buildContent(BlockType type) {
    if (type == BlockType.divider) {
      return const Divider(height: 24);
    }

    if (type == BlockType.task) {
      return Row(
        children: [
          GestureDetector(
            onTap: widget.onToggleComplete,
            child: Container(
              width: 20, height: 20,
              margin: const EdgeInsets.only(right: 8, top: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.block.completed ? Theme.of(context).colorScheme.primary : Colors.grey,
                  width: 2,
                ),
                color: widget.block.completed ? Theme.of(context).colorScheme.primary : Colors.transparent,
              ),
              child: widget.block.completed ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
          ),
          Expanded(child: _buildTextField(type)),
        ],
      );
    }

    return _buildTextField(type);
  }

  Widget _buildTextField(BlockType type) {
    final style = _getTextStyle(type);

    if (!widget.isEditing) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            widget.block.content,
            style: style,
            maxLines: null,
          ),
        ),
      );
    }

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      style: style,
      maxLines: null,
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        hintText: _getHint(type),
        hintStyle: style?.copyWith(color: Colors.grey.shade400),
      ),
      onChanged: (v) {
        if (v.endsWith('/')) {
          widget.onSlashTrigger?.call();
        }
        widget.onContentChanged?.call(v);
      },
      textInputAction: TextInputAction.newline,
    );
  }

  TextStyle? _getTextStyle(BlockType type) {
    final theme = Theme.of(context);
    switch (type) {
      case BlockType.heading1: return theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold);
      case BlockType.heading2: return theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold);
      case BlockType.heading3: return theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600);
      case BlockType.code: return theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace', backgroundColor: Colors.grey.shade100);
      case BlockType.callout: return theme.textTheme.bodyMedium;
      case BlockType.bulletList: return theme.textTheme.bodyMedium;
      case BlockType.numberedList: return theme.textTheme.bodyMedium;
      case BlockType.task: return theme.textTheme.bodyMedium?.copyWith(decoration: widget.block.completed ? TextDecoration.lineThrough : null);
      default: return theme.textTheme.bodyMedium;
    }
  }

  String _getHint(BlockType type) {
    switch (type) {
      case BlockType.task: return 'Task: type something...';
      case BlockType.event: return 'Event: type description...';
      case BlockType.reminder: return 'Reminder: what to be reminded about?';
      case BlockType.timer: return 'Timer duration (e.g., 25 min)...';
      case BlockType.habit: return 'Habit name...';
      case BlockType.bulletList: return 'List item...';
      case BlockType.numberedList: return 'List item...';
      case BlockType.code: return 'Write code...';
      case BlockType.toggle: return 'Toggle title...';
      case BlockType.callout: return 'Callout text...';
      default: return 'Type here or / for blocks...';
    }
  }
}
