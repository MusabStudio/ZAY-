import 'package:flutter/material.dart';
import '../../../core/db/collections/block_types.dart';

class SlashMenu {
  static void show(BuildContext context, Offset position, void Function(BlockType) onSelect) {
    final RenderBox? renderBox = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    showMenu<BlockType>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(1, 1),
        Offset.zero & renderBox.size,
      ),
      items: BlockType.values.map((type) {
        return PopupMenuItem<BlockType>(
          value: type,
          child: Row(
            children: [
              Icon(_getIcon(type), size: 18, color: _getColor(type)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(type.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    Text(_getDescription(type), style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    ).then((selected) {
      if (selected != null) onSelect(selected);
    });
  }

  static IconData _getIcon(BlockType type) {
    switch (type) {
      case BlockType.text: return Icons.text_fields;
      case BlockType.heading1: return Icons.looks_one;
      case BlockType.heading2: return Icons.looks_two;
      case BlockType.heading3: return Icons.looks_3;
      case BlockType.task: return Icons.check_box;
      case BlockType.event: return Icons.event;
      case BlockType.reminder: return Icons.notifications;
      case BlockType.timer: return Icons.timer;
      case BlockType.habit: return Icons.local_fire_department;
      case BlockType.divider: return Icons.horizontal_rule;
      case BlockType.bulletList: return Icons.format_list_bulleted;
      case BlockType.numberedList: return Icons.format_list_numbered;
      case BlockType.code: return Icons.code;
      case BlockType.toggle: return Icons.unfold_more;
      case BlockType.callout: return Icons.campaign;
      case BlockType.image: return Icons.image;
      case BlockType.voiceNote: return Icons.mic;
    }
  }

  static Color _getColor(BlockType type) {
    switch (type) {
      case BlockType.text: return Colors.grey;
      case BlockType.heading1: case BlockType.heading2: case BlockType.heading3: return Colors.blue;
      case BlockType.task: return Colors.green;
      case BlockType.event: return Colors.orange;
      case BlockType.reminder: return Colors.red;
      case BlockType.timer: return Colors.purple;
      case BlockType.habit: return Colors.orange;
      case BlockType.divider: return Colors.grey;
      case BlockType.bulletList: case BlockType.numberedList: return Colors.blueGrey;
      case BlockType.code: return Colors.teal;
      case BlockType.toggle: return Colors.indigo;
      case BlockType.callout: return Colors.amber;
      case BlockType.image: return Colors.pink;
      case BlockType.voiceNote: return Colors.deepPurple;
    }
  }

  static String _getDescription(BlockType type) {
    switch (type) {
      case BlockType.text: return 'Plain text';
      case BlockType.heading1: return 'Big section heading';
      case BlockType.heading2: return 'Medium section heading';
      case BlockType.heading3: return 'Small section heading';
      case BlockType.task: return 'Checkable to-do item';
      case BlockType.event: return 'Calendar event';
      case BlockType.reminder: return 'Notification reminder';
      case BlockType.timer: return 'Focus timer session';
      case BlockType.habit: return 'Daily habit tracker';
      case BlockType.divider: return 'Visual separator';
      case BlockType.bulletList: return 'Bulleted list item';
      case BlockType.numberedList: return 'Numbered list item';
      case BlockType.code: return 'Code block';
      case BlockType.toggle: return 'Collapsible section';
      case BlockType.callout: return 'Highlighted note';
      case BlockType.image: return 'Add an image';
      case BlockType.voiceNote: return 'Record voice note';
    }
  }
}
