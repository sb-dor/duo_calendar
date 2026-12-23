import 'package:material_ui/material_ui.dart';

import 'editor.dart';
import 'model.dart';
import 'theme.dart';
import 'timeline.dart';
import 'ui.dart';

/// Month grid with the selected day's agenda below it.
class MonthView extends StatelessWidget {
  const MonthView({super.key, required this.store, required this.bottomInset});

  final CalendarStore store;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final selected = store.selected;
    final first = DateTime(selected.year, selected.month);
    final start = addDays(first, 1 - first.weekday);
    final length = DateTime(first.year, first.month + 1, 0).day;
    final weeks = ((first.weekday - 1 + length) / 7).ceil();
    final agenda = [...store.timedOn(selected), ...store.allDayOn(selected)];
    return ListView(
      padding: EdgeInsets.only(bottom: bottomInset),
      children: [
        Row(
          children: [
            for (final name in weekdayNames)
              Expanded(
                child: Center(child: Text(name, style: context.look.caption)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var w = 0; w < weeks; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: _cell(context, addDays(start, w * 7 + d), first.month),
                ),
            ],
          ),
        const Gap(),
        Text(
          '${weekdayNames[selected.weekday - 1]}, ${selected.day} ${monthNames[selected.month - 1]}',
          style: context.look.section,
        ),
        const SizedBox(height: 6),
        if (agenda.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text('Nothing planned', style: context.look.hint),
          ),
        for (final item in agenda)
          ItemRow(store: store, item: item, day: selected),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime day, int month) {
    final timed = store.timedOn(day).isNotEmpty;
    final tasks = store.allDayOn(day).any((i) => i.kind == ItemKind.task);
    return Semantics(
      selected: day == store.selected,
      child: InkResponse(
        onTap: () => store.select(day),
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DayNumber(
                day: day,
                highlighted: day == store.today,
                selected: day == store.selected,
                dimmed: day.month != month,
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (timed) _dot(context.look.accent),
                  if (tasks) _dot(context.look.muted),
                  const SizedBox(height: 5),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 5,
    height: 5,
    margin: const EdgeInsets.symmetric(horizontal: 1),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.store,
    required this.item,
    required this.day,
    this.showDate = false,
  });

  final CalendarStore store;
  final CalendarItem item;
  final DateTime day;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final done = item.isDoneOn(day);
    final details = [
      if (showDate) '${day.day} ${monthNames[day.month - 1]}',
      if (!item.isAllDay)
        '${formatMinutes(item.start!)}–${formatMinutes(item.end!)}',
      if (item.kind == ItemKind.habit) 'Every day',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: TapSurface(
        color: context.look.raised,
        radius: 12,
        onTap: () => showEditor(context, store, day: day, item: item),
        child: Row(
          children: [
            Checkbox(
              value: done,
              semanticLabel: 'Done: ${item.title}',
              onChanged: (_) => store.toggleDone(item, day),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        color: done ? context.look.muted : context.look.text,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(details, style: context.look.caption),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
