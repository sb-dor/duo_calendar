import 'dart:math' as math;

import 'package:flutter/foundation.dart';

enum ItemKind { event, task, habit }

enum CalendarMode { month, threeDays, day }

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar arithmetic, not Duration, so daylight saving changes are safe.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Moves by whole months, clamping the day (31 Jan -> 28 Feb).
DateTime addMonths(DateTime d, int n) {
  final last = DateTime(d.year, d.month + n + 1, 0).day;
  return DateTime(d.year, d.month + n, math.min(d.day, last));
}

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String formatMinutes(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

@immutable
class CalendarItem {
  const CalendarItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.date,
    this.start,
    this.end,
    this.doneDays = const {},
  });

  final int id;
  final String title;
  final ItemKind kind;

  /// The day of the item; for a habit, the first day it repeats from.
  final DateTime date;

  /// Minutes from midnight. Null for all-day items.
  final int? start;
  final int? end;
  final Set<DateTime> doneDays;

  bool get isAllDay => start == null;
  bool isDoneOn(DateTime day) => doneDays.contains(dayOf(day));
  bool occursOn(DateTime day) =>
      kind == ItemKind.habit ? !dayOf(day).isBefore(date) : dayOf(day) == date;

  CalendarItem toggled(DateTime day) {
    final key = dayOf(day);
    final next = {...doneDays};
    if (!next.remove(key)) next.add(key);
    return CalendarItem(
      id: id,
      title: title,
      kind: kind,
      date: date,
      start: start,
      end: end,
      doneDays: next,
    );
  }
}

class CalendarStore extends ChangeNotifier {
  CalendarStore({DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    _selected = today;
    _seed();
  }

  final DateTime Function() clock;
  final List<CalendarItem> _items = [];
  late DateTime _selected;
  CalendarMode _mode = CalendarMode.threeDays;
  bool _earlyHoursVisible = false;
  int _nextId = 1;

  DateTime get today => dayOf(clock());
  DateTime get selected => _selected;
  CalendarMode get mode => _mode;
  bool get earlyHoursVisible => _earlyHoursVisible;
  List<CalendarItem> get items => List.unmodifiable(_items);

  void select(DateTime day) {
    _selected = dayOf(day);
    notifyListeners();
  }

  void setMode(CalendarMode mode) {
    _mode = mode;
    notifyListeners();
  }

  void toggleEarlyHours() {
    _earlyHoursVisible = !_earlyHoursVisible;
    notifyListeners();
  }

  void step(int direction, CalendarMode visibleMode) {
    select(switch (visibleMode) {
      CalendarMode.month => addMonths(_selected, direction),
      CalendarMode.threeDays => addDays(_selected, 3 * direction),
      CalendarMode.day => addDays(_selected, direction),
    });
  }

  List<CalendarItem> allDayOn(DateTime day) =>
      _items.where((i) => i.isAllDay && i.occursOn(day)).toList()
        ..sort((a, b) => a.kind.index.compareTo(b.kind.index));

  List<CalendarItem> timedOn(DateTime day) =>
      _items.where((i) => !i.isAllDay && i.occursOn(day)).toList()
        ..sort((a, b) => a.start!.compareTo(b.start!));

  int get openTasks => _items
      .where(
        (i) =>
            i.kind == ItemKind.task &&
            !i.date.isAfter(today) &&
            !i.isDoneOn(i.date),
      )
      .length;

  int get openHabits => _items
      .where(
        (i) =>
            i.kind == ItemKind.habit && i.occursOn(today) && !i.isDoneOn(today),
      )
      .length;

  void toggleDone(CalendarItem item, DateTime day) {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index < 0) return;
    _items[index] = _items[index].toggled(day);
    notifyListeners();
  }

  /// Adds an item, or replaces [replacing] and keeps its completion marks.
  void save({
    CalendarItem? replacing,
    required String title,
    required ItemKind kind,
    required DateTime date,
    int? start,
    int? end,
  }) {
    final index = replacing == null
        ? -1
        : _items.indexWhere((i) => i.id == replacing.id);
    final item = CalendarItem(
      id: index < 0 ? _nextId++ : _items[index].id,
      title: title,
      kind: kind,
      date: dayOf(date),
      start: start,
      end: end,
      doneDays: index < 0 ? const {} : _items[index].doneDays,
    );
    if (index < 0) {
      _items.add(item);
    } else {
      _items[index] = item;
    }
    if (start != null && start < 9 * 60) _earlyHoursVisible = true;
    notifyListeners();
  }

  void delete(CalendarItem item) {
    _items.removeWhere((i) => i.id == item.id);
    notifyListeners();
  }

  void _seed() {
    void add(String title, ItemKind kind, int offset, [int? start, int? end]) =>
        _items.add(
          CalendarItem(
            id: _nextId++,
            title: title,
            kind: kind,
            date: addDays(today, offset),
            start: start,
            end: end,
          ),
        );

    add('Pay internet bill', ItemKind.task, 0);
    add('Buy groceries', ItemKind.task, 0);
    add('Send invoice to client', ItemKind.task, 0);
    add('Book train tickets', ItemKind.task, 4);
    add('Read 15 min', ItemKind.habit, -14);
    add('Morning stretch', ItemKind.habit, -14);
    add('Drink 2 L of water', ItemKind.habit, -14);
    add('Spanish practice', ItemKind.habit, -14);
    add('Team call', ItemKind.event, 0, 11 * 60, 12 * 60);
    add('Lunch with Sam', ItemKind.event, 0, 13 * 60, 14 * 60);
    add('Dentist', ItemKind.event, 1, 10 * 60, 11 * 60);
    add('Design review', ItemKind.event, 1, 14 * 60, 15 * 60 + 30);
    add('Portfolio sync', ItemKind.event, 1, 15 * 60, 16 * 60);
    add('Farmers market', ItemKind.event, 2, 12 * 60, 13 * 60 + 30);
    add('Gym', ItemKind.event, 5, 18 * 60, 19 * 60);
  }
}

class PlacedItem {
  const PlacedItem(this.item, this.lane, this.lanes);
  final CalendarItem item;
  final int lane;
  final int lanes;
}

/// Puts overlapping timed items side by side.
List<PlacedItem> placeItems(List<CalendarItem> items) {
  final sorted = [...items]..sort((a, b) => a.start!.compareTo(b.start!));
  final result = <PlacedItem>[];
  var cluster = <(CalendarItem, int)>[];
  var laneEnds = <int>[];

  void flush() {
    for (final (item, lane) in cluster) {
      result.add(PlacedItem(item, lane, laneEnds.length));
    }
    cluster = [];
    laneEnds = [];
  }

  for (final item in sorted) {
    if (laneEnds.isNotEmpty && laneEnds.every((e) => e <= item.start!)) flush();
    var lane = laneEnds.indexWhere((e) => e <= item.start!);
    if (lane < 0) {
      lane = laneEnds.length;
      laneEnds.add(item.end!);
    } else {
      laneEnds[lane] = item.end!;
    }
    cluster.add((item, lane));
  }
  flush();
  return result;
}
