import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'model.dart';
import 'theme.dart';
import 'ui.dart';

/// A bottom sheet in one column; a dialog in the right pane next to a fold,
/// so the form never lies across it.
Future<void> showEditor(
  BuildContext context,
  CalendarStore store, {
  required DateTime day,
  CalendarItem? item,
  int? start,
}) {
  final editor = _Editor(store: store, day: day, item: item, start: start);
  final spec = LayoutSpec.of(
    MediaQuery.sizeOf(context),
    MediaQuery.displayFeaturesOf(context),
  );
  if (spec.kind == LayoutKind.twoPane) {
    return showDialog(
      context: context,
      useSafeArea: false,
      builder: (context) => Padding(
        padding: EdgeInsets.only(left: spec.leftWidth + spec.gutter),
        child: SafeArea(
          left: false,
          child: Dialog(
            insetPadding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: editor,
            ),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(top: false, child: editor),
    ),
  );
}

class _Editor extends StatefulWidget {
  const _Editor({
    required this.store,
    required this.day,
    this.item,
    this.start,
  });

  final CalendarStore store;
  final DateTime day;
  final CalendarItem? item;
  final int? start;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final _title = TextEditingController(text: widget.item?.title);
  late ItemKind _kind = widget.item?.kind ?? ItemKind.event;
  late DateTime _date = widget.item?.date ?? widget.day;
  late int _start = widget.item?.start ?? widget.start ?? 10 * 60;
  late int _length = widget.item?.start == null
      ? 60
      : widget.item!.end! - widget.item!.start!;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final timed = _kind == ItemKind.event;
    widget.store.save(
      replacing: widget.item,
      title: _title.text.trim(),
      kind: _kind,
      date: _date,
      start: timed ? _start : null,
      end: timed ? math.min(24 * 60, _start + _length) : null,
    );
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _start ~/ 60, minute: _start % 60),
    );
    if (picked != null && mounted) {
      setState(() => _start = picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lengths = {30, 60, 90, 120, _length}.toList()..sort();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            autofocus: widget.item == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(),
            ),
          ),
          const Gap(),
          SegmentedButton<ItemKind>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ItemKind.event, label: Text('Event')),
              ButtonSegment(value: ItemKind.task, label: Text('Task')),
              ButtonSegment(value: ItemKind.habit, label: Text('Habit')),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const Gap(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text('${_date.day} ${monthNames[_date.month - 1]}'),
              ),
              if (_kind == ItemKind.event) ...[
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 16),
                  label: Text(formatMinutes(_start)),
                ),
                DropdownButton<int>(
                  value: _length,
                  items: [
                    for (final l in lengths)
                      DropdownMenuItem(value: l, child: Text('$l min')),
                  ],
                  onChanged: (l) => setState(() => _length = l!),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.item != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.look.alert,
                  ),
                  onPressed: () {
                    widget.store.delete(widget.item!);
                    Navigator.pop(context);
                  },
                  child: const Text('Delete'),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const Gap.small(),
              ValueListenableBuilder(
                valueListenable: _title,
                builder: (context, value, _) => FilledButton(
                  onPressed: value.text.trim().isEmpty ? null : _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
