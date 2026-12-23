import 'package:duo_calendar/src/model.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarItem event(int id, int start, int end) => CalendarItem(
  id: id,
  title: '$id',
  kind: ItemKind.event,
  date: DateTime(2026, 12, 17),
  start: start,
  end: end,
);

void main() {
  test('month step clamps the day', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 15));
  });

  test('overlapping events share width, separate ones do not', () {
    final placed = placeItems([
      event(1, 600, 660),
      event(2, 630, 690),
      event(3, 660, 720),
      event(4, 720, 780),
    ]);
    expect(
      [for (final p in placed) (p.item.id, p.lane, p.lanes)],
      [(1, 0, 2), (2, 1, 2), (3, 0, 2), (4, 0, 1)],
    );
  });

  test('habits are completed per day', () {
    final store = CalendarStore(clock: () => DateTime(2026, 12, 17, 9, 43));
    final habit = store.items.firstWhere((i) => i.kind == ItemKind.habit);
    store.toggleDone(habit, store.today);
    final updated = store.items.firstWhere((i) => i.id == habit.id);
    expect(updated.isDoneOn(store.today), isTrue);
    expect(updated.isDoneOn(addDays(store.today, 1)), isFalse);
    expect(store.openHabits, 3);
  });

  test('adding an early event reveals the early hours', () {
    final store = CalendarStore(clock: () => DateTime(2026, 12, 17));
    store.save(
      title: 'Run',
      kind: ItemKind.event,
      date: store.today,
      start: 420,
      end: 480,
    );
    expect(store.earlyHoursVisible, isTrue);
  });
}
