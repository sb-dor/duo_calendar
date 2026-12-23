import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'editor.dart';
import 'model.dart';
import 'theme.dart';
import 'ui.dart';

const _gutterWidth = 44.0;
const _hourHeight = 56.0;
const _firstHour = 9;

class TimelineView extends StatefulWidget {
  const TimelineView({
    super.key,
    required this.store,
    required this.days,
    required this.bottomInset,
  });

  final CalendarStore store;
  final int days;

  /// Room below the last hour for the quick add button.
  final double bottomInset;

  @override
  State<TimelineView> createState() => _TimelineViewState();
}

class _TimelineViewState extends State<TimelineView> {
  final _scroll = ScrollController();
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    _scroll.dispose();
    super.dispose();
  }

  CalendarStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final days = [
      for (var i = 0; i < widget.days; i++) addDays(store.selected, i),
    ];
    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() < 200) return;
        store.step(
          v < 0 ? 1 : -1,
          widget.days == 1 ? CalendarMode.day : CalendarMode.threeDays,
        );
      },
      child: Panel(
        child: LayoutBuilder(
          builder: (context, box) => Column(
            children: [
              _header(days),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(48, box.maxHeight * .32),
                ),
                child: SingleChildScrollView(child: _allDay(days)),
              ),
              Divider(height: 1, color: context.look.line),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.only(bottom: widget.bottomInset),
                  child: Column(
                    children: [
                      if (!store.earlyHoursVisible) _collapsedHours(days),
                      _hours(days),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(List<DateTime> days) => Row(
    children: [
      SizedBox(
        width: _gutterWidth,
        child: IconButton(
          tooltip: store.earlyHoursVisible
              ? 'Hide early hours'
              : 'Show early hours',
          onPressed: store.toggleEarlyHours,
          icon: Icon(
            store.earlyHoursVisible ? Icons.unfold_less : Icons.unfold_more,
            size: 18,
            color: context.look.muted,
          ),
        ),
      ),
      for (final day in days)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  weekdayNames[day.weekday - 1],
                  style: context.look.caption,
                ),
                const SizedBox(height: 3),
                DayNumber(day: day, highlighted: day == store.today),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _allDay(List<DateTime> days) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: _gutterWidth,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, right: 6),
            child: Text(
              'all\nday',
              textAlign: TextAlign.right,
              style: context.look.small.copyWith(fontSize: 10, height: 1.1),
            ),
          ),
        ),
        for (final day in days)
          Expanded(
            child: Container(
              decoration: _columnBorder,
              padding: const EdgeInsets.fromLTRB(2, 2, 2, 4),
              child: Column(
                children: [
                  for (final item in store.allDayOn(day))
                    _AllDayChip(store: store, item: item, day: day),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget _collapsedHours(List<DateTime> days) {
    final hidden = days
        .expand(store.timedOn)
        .where((i) => i.start! < _firstHour * 60)
        .length;
    return InkWell(
      onTap: store.toggleEarlyHours,
      child: Container(
        height: 32,
        color: context.look.raised.withValues(alpha: .5),
        padding: const EdgeInsets.only(left: 6),
        alignment: Alignment.centerLeft,
        child: Text(
          hidden == 0 ? '00–09' : '00–09 · $hidden hidden',
          style: context.look.small,
        ),
      ),
    );
  }

  Widget _hours(List<DateTime> days) {
    final first = store.earlyHoursVisible ? 0 : _firstHour;
    final height = (24 - first) * _hourHeight;
    return SizedBox(
      height: height + 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _gutterWidth,
            height: height + 8,
            child: Stack(
              children: [
                for (var h = first; h < 24; h++)
                  Positioned(
                    top: (h - first) * _hourHeight + 2,
                    right: 6,
                    child: Text(
                      formatMinutes(h * 60),
                      style: context.look.small,
                    ),
                  ),
              ],
            ),
          ),
          for (final day in days)
            Expanded(child: _dayColumn(day, first, height)),
        ],
      ),
    );
  }

  Widget _dayColumn(DateTime day, int first, double height) {
    final now = store.clock();
    final nowMinutes = now.hour * 60 + now.minute;
    double y(int minutes) => (minutes - first * 60) / 60 * _hourHeight;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => showEditor(
          context,
          store,
          day: day,
          start: math.min(
            23 * 60,
            (first + d.localPosition.dy ~/ _hourHeight) * 60,
          ),
        ),
        child: Container(
          height: height,
          decoration: _columnBorder,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (var h = first; h < 24; h++)
                Positioned(
                  top: (h - first) * _hourHeight,
                  left: 0,
                  right: 0,
                  child: Divider(height: 1, color: context.look.line),
                ),
              for (final p in placeItems(store.timedOn(day)))
                if (p.item.end! > first * 60)
                  Positioned(
                    top: math.max(0, y(p.item.start!)) + 1,
                    height: math.max(
                      24,
                      y(p.item.end!) - math.max(0, y(p.item.start!)) - 2,
                    ),
                    left: box.maxWidth / p.lanes * p.lane + 2,
                    width: box.maxWidth / p.lanes - 4,
                    child: _EventCard(store: store, item: p.item, day: day),
                  ),
              if (day == store.today && nowMinutes >= first * 60)
                Positioned(
                  top: y(nowMinutes) - 3,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: context.look.alert,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1.5,
                            color: context.look.alert,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration get _columnBorder => BoxDecoration(
    border: Border(left: BorderSide(color: context.look.line)),
  );
}

class DayNumber extends StatelessWidget {
  const DayNumber({
    super.key,
    required this.day,
    required this.highlighted,
    this.selected = false,
    this.dimmed = false,
  });

  final DateTime day;
  final bool highlighted;
  final bool selected;
  final bool dimmed;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: highlighted
          ? context.look.text
          : selected
          ? context.look.selected
          : null,
    ),
    child: Text(
      '${day.day}',
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: highlighted
            ? context.look.inverse
            : dimmed
            ? context.look.muted.withValues(alpha: .6)
            : context.look.text,
      ),
    ),
  );
}

class _AllDayChip extends StatelessWidget {
  const _AllDayChip({
    required this.store,
    required this.item,
    required this.day,
  });

  final CalendarStore store;
  final CalendarItem item;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final done = item.isDoneOn(day);
    final habit = item.kind == ItemKind.habit;
    final future = habit && day.isAfter(store.today);
    return Semantics(
      checked: done,
      enabled: true,
      button: true,
      child: Opacity(
        opacity: done || future ? .6 : 1,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: TapSurface(
            color: habit ? context.look.habit : context.look.event,
            radius: 5,
            onTap: () => store.toggleDone(item, day),
            onLongPress: () => showEditor(context, store, day: day, item: item),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  Icon(
                    done ? Icons.check_circle : Icons.circle_outlined,
                    size: 11,
                    color: context.look.text,
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.store,
    required this.item,
    required this.day,
  });

  final CalendarStore store;
  final CalendarItem item;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final done = item.isDoneOn(day);
    return Opacity(
      opacity: done ? .55 : 1,
      child: TapSurface(
        color: item.kind == ItemKind.habit
            ? context.look.habit
            : context.look.event,
        radius: 8,
        onTap: () => showEditor(context, store, day: day, item: item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              checked: done,
              enabled: true,
              label: 'Done: ${item.title}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => store.toggleDone(item, day),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 5, 4, 10),
                  child: Icon(
                    done ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 14,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, right: 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${item.title}\n',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      TextSpan(
                        text:
                            '${formatMinutes(item.start!)}–${formatMinutes(item.end!)}',
                        style: context.look.small.copyWith(
                          color: context.look.eventDetail,
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.fade,
                  style: const TextStyle(fontSize: 12, height: 1.25),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
