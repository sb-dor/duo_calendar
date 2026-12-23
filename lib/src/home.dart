import 'package:material_ui/material_ui.dart';

import 'editor.dart';
import 'layout.dart';
import 'model.dart';
import 'month.dart';
import 'theme.dart';
import 'timeline.dart';
import 'ui.dart';

const _tabs = [
  ('Tasks', Icons.check_box_outlined),
  ('Calendar', Icons.calendar_month_outlined),
  ('Budget', Icons.account_balance_wallet_outlined),
  ('Rhythm', Icons.monitor_heart_outlined),
  ('Reports', Icons.bar_chart),
];

/// Room to scroll the last row clear of the quick add button.
const _buttonSpace = 84.0;

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store});

  final CalendarStore store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Global keys carry scroll positions across a layout switch, so opening
  // the Duo keeps the hour the user was looking at.
  final _timelineKey = GlobalKey();
  final _monthKey = GlobalKey();
  int _tab = 1;

  CalendarStore get store => widget.store;

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final spec = LayoutSpec.of(
          MediaQuery.sizeOf(context),
          MediaQuery.displayFeaturesOf(context),
        );
        // The fold is measured from the window edge, the panes from the safe
        // area's.
        final left = PagePadding.leftOf(context);
        return PagePadding(
          compact: spec.kind == LayoutKind.short,
          child: switch (spec.kind) {
            LayoutKind.single => _single(),
            LayoutKind.short => _short(),
            LayoutKind.twoPane => _twoPane(spec.leftWidth - left, spec.gutter),
          },
        );
      },
    ),
  );

  Widget _single() => Column(
    children: [
      Expanded(
        child: _tab == 1
            ? Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(store.mode),
                      const SizedBox(height: 10),
                      _modes(CalendarMode.values, store.mode),
                      const Gap.small(),
                      _stepper(store.mode),
                      const SizedBox(height: 10),
                      Expanded(child: _calendar(store.mode, _buttonSpace)),
                    ],
                  ),
                  Positioned(right: 12, bottom: 12, child: _quickAdd()),
                ],
              )
            : _otherTab(0),
      ),
      const Gap.small(),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: _nav(Axis.horizontal),
      ),
    ],
  );

  Widget _short() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(width: 56, child: _nav(Axis.vertical)),
      const Gap(),
      if (_tab == 1) ...[
        SizedBox(
          width: 200,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(store.mode, stacked: true),
                const Gap(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _modes(CalendarMode.values, store.mode),
                ),
                const Gap.small(),
                FittedBox(fit: BoxFit.scaleDown, child: _stepper(store.mode)),
              ],
            ),
          ),
        ),
        const Gap(),
        Expanded(child: _calendar(store.mode, 12)),
      ] else
        Expanded(child: _otherTab(12)),
    ],
  );

  Widget _twoPane(double leftWidth, double gutter) {
    // The month is always on the left here, so the right side shows hours.
    final mode = store.mode == CalendarMode.day
        ? CalendarMode.day
        : CalendarMode.threeDays;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: leftWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(CalendarMode.month),
              const Gap(),
              Expanded(
                child: MonthView(key: _monthKey, store: store, bottomInset: 0),
              ),
              const Gap.small(),
              _nav(Axis.horizontal),
            ],
          ),
        ),
        SizedBox(width: gutter),
        Expanded(
          child: _tab == 1
              ? Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _modes(const [
                              CalendarMode.threeDays,
                              CalendarMode.day,
                            ], mode),
                            _stepper(mode),
                          ],
                        ),
                        const Gap(),
                        Expanded(child: _calendar(mode, _buttonSpace)),
                      ],
                    ),
                    Positioned(right: 12, bottom: 12, child: _quickAdd()),
                  ],
                )
              : _otherTab(12),
        ),
      ],
    );
  }

  Widget _calendar(CalendarMode mode, double bottomInset) =>
      mode == CalendarMode.month
      ? MonthView(key: _monthKey, store: store, bottomInset: bottomInset)
      : TimelineView(
          key: _timelineKey,
          store: store,
          days: mode == CalendarMode.day ? 1 : 3,
          bottomInset: bottomInset,
        );

  Widget _header(CalendarMode mode, {bool stacked = false}) {
    final day = store.selected;
    final month = monthNames[day.month - 1];
    final last = addDays(day, 2);
    final range = switch (mode) {
      CalendarMode.month => null,
      CalendarMode.day => '${weekdayNames[day.weekday - 1]}, ${day.day} $month',
      CalendarMode.threeDays when last.month == day.month =>
        '${day.day}–${last.day} $month',
      CalendarMode.threeDays =>
        '${day.day} $month – ${last.day} ${monthNames[last.month - 1]}',
    };
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$month ${day.year}',
          style: context.look.title.copyWith(height: 1.15),
        ),
        if (range != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(range, style: context.look.subtitle),
          ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        RoundButton(Icons.sync, 'Sync', () => _notInTest('Sync')),
        RoundButton(Icons.event_outlined, 'Go to date', _goToDate),
        RoundButton(Icons.add, 'Add', _add),
        RoundButton(
          Icons.person_outline,
          'Profile',
          () => _notInTest('Profile'),
        ),
      ],
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 10), actions],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        crossAxisAlignment: range == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Expanded(child: title),
          actions,
        ],
      ),
    );
  }

  Widget _modes(List<CalendarMode> modes, CalendarMode current) => Panel.pill(
    padding: const EdgeInsets.all(3),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final mode in modes)
          PillOption(
            selected: mode == current,
            radius: 20,
            onTap: () => store.setMode(mode),
            builder: (color) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              child: Text(switch (mode) {
                CalendarMode.month => 'Month',
                CalendarMode.threeDays => '3 days',
                CalendarMode.day => 'Day',
              }, style: context.look.control.copyWith(color: color)),
            ),
          ),
      ],
    ),
  );

  Widget _stepper(CalendarMode mode) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      RoundButton(Icons.chevron_left, 'Previous', () => store.step(-1, mode)),
      Material(
        color: context.look.card,
        shape: StadiumBorder(side: BorderSide(color: context.look.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => store.select(store.today),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Today',
              style: context.look.control.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      RoundButton(Icons.chevron_right, 'Next', () => store.step(1, mode)),
    ],
  );

  Widget _nav(Axis axis) {
    final buttons = [
      for (var i = 0; i < _tabs.length; i++)
        Expanded(
          child: PillOption(
            selected: i == _tab,
            radius: 26,
            onTap: () => setState(() => _tab = i),
            builder: (color) => Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Badge(
                      isLabelVisible: _badge(i) > 0,
                      label: Text('${_badge(i)}'),
                      backgroundColor: context.look.alert,
                      textColor: context.look.inverse,
                      child: Icon(_tabs[i].$2, size: 21, color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _tabs[i].$1,
                      style: TextStyle(fontSize: 10.5, color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ];
    return Panel.pill(
      height: axis == Axis.horizontal ? 60 : null,
      padding: const EdgeInsets.all(4),
      child: Flex(direction: axis, children: buttons),
    );
  }

  int _badge(int tab) => switch (tab) {
    0 => store.openTasks,
    3 => store.openHabits,
    _ => 0,
  };

  Widget _otherTab(double bottomInset) {
    final kind = switch (_tab) {
      0 => ItemKind.task,
      3 => ItemKind.habit,
      _ => null,
    };
    final items = store.items.where((i) => i.kind == kind).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return ListView(
      padding: EdgeInsets.only(bottom: bottomInset),
      children: [
        Text(_tabs[_tab].$1, style: context.look.title),
        const Gap(),
        if (kind == null)
          Text(
            'This section is not part of the test app.',
            style: context.look.hint,
          )
        else if (items.isEmpty)
          Text('Nothing here yet', style: context.look.hint),
        for (final item in items)
          ItemRow(
            store: store,
            item: item,
            day: kind == ItemKind.habit ? store.today : item.date,
            showDate: kind == ItemKind.task,
          ),
      ],
    );
  }

  Widget _quickAdd() => FloatingActionButton(
    tooltip: 'Quick add',
    shape: const CircleBorder(),
    backgroundColor: context.look.text,
    foregroundColor: context.look.inverse,
    onPressed: _add,
    child: const Icon(Icons.mic_none),
  );

  void _add() => showEditor(context, store, day: store.selected);

  Future<void> _goToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: store.selected,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) store.select(picked);
  }

  void _notInTest(String name) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$name is not part of the test app'),
      ),
    );
}
