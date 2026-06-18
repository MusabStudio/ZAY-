enum BlockType {
  text('Text'),
  heading1('Heading 1'),
  heading2('Heading 2'),
  heading3('Heading 3'),
  task('Task'),
  event('Event'),
  reminder('Reminder'),
  timer('Timer'),
  habit('Habit'),
  divider('Divider'),
  bulletList('Bullet List'),
  numberedList('Numbered List'),
  code('Code'),
  toggle('Toggle'),
  callout('Callout'),
  image('Image'),
  voiceNote('Voice Note');

  final String label;
  const BlockType(this.label);

  String get icon {
    switch (this) {
      case BlockType.text: return 'text_fields';
      case BlockType.heading1: return 'looks_one';
      case BlockType.heading2: return 'looks_two';
      case BlockType.heading3: return 'looks_3';
      case BlockType.task: return 'check_box';
      case BlockType.event: return 'event';
      case BlockType.reminder: return 'notifications';
      case BlockType.timer: return 'timer';
      case BlockType.habit: return 'local_fire_department';
      case BlockType.divider: return 'horizontal_rule';
      case BlockType.bulletList: return 'format_list_bulleted';
      case BlockType.numberedList: return 'format_list_numbered';
      case BlockType.code: return 'code';
      case BlockType.toggle: return 'unfold_more';
      case BlockType.callout: return 'campaign';
      case BlockType.image: return 'image';
      case BlockType.voiceNote: return 'mic';
    }
  }
}
