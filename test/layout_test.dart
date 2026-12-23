import 'dart:io';

import 'package:duo_calendar/src/app.dart';
import 'package:duo_calendar/src/model.dart';
import 'package:duo_calendar/src/month.dart';
import 'package:duo_calendar/src/preview.dart';
import 'package:duo_calendar/src/timeline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const extraDevices = [
  PreviewDevice(
    'Duo closed side',
    Size(678, 466),
    EdgeInsets.only(right: 84, bottom: 34),
  ),
  PreviewDevice('iPhone SE', Size(375, 667), EdgeInsets.only(top: 20)),
  PreviewDevice('Small Android', Size(360, 640), EdgeInsets.only(top: 24)),
  PreviewDevice(
    'iPad 11',
    Size(834, 1210),
    EdgeInsets.only(top: 24, bottom: 20),
  ),
  PreviewDevice(
    'iPad 13 side',
    Size(1376, 1032),
    EdgeInsets.only(top: 24, bottom: 20),
  ),
];

void useDevice(WidgetTester tester, PreviewDevice d) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = d.size;
  final padding = FakeViewPadding(
    left: d.padding.left,
    top: d.padding.top,
    right: d.padding.right,
    bottom: d.padding.bottom,
  );
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  tester.view.displayFeatures = d.features;
  addTearDown(tester.view.reset);
}

Future<CalendarStore> pumpApp(WidgetTester tester) async {
  final store = CalendarStore(clock: () => DateTime(2026, 12, 17, 9, 43));
  await tester.pumpWidget(CalendarApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  setUpAll(() async {
    // Real glyph widths, so overflow checks and pictures are meaningful.
    final root = Platform.environment['FLUTTER_ROOT']!;
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('CupertinoSystemText', 'Roboto-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final bytes = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final device in [...previewDevices, ...extraDevices]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('${device.name} fits every mode and tab at x$scale', (
        tester,
      ) async {
        useDevice(tester, device);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final store = await pumpApp(tester);
        for (final mode in CalendarMode.values) {
          store.setMode(mode);
          await tester.pumpAndSettle();
        }
        for (final tab in ['Tasks', 'Budget', 'Rhythm', 'Calendar']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byTooltip('Add'));
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final device in [...previewDevices, ...extraDevices]) {
    testWidgets('${device.name} draws inside the safe area', (tester) async {
      useDevice(tester, device);
      final store = await pumpApp(tester);
      final safe = device.padding.deflateRect(Offset.zero & device.size);
      for (final mode in CalendarMode.values) {
        store.setMode(mode);
        await tester.pumpAndSettle();
        for (final view in [
          find.byType(TimelineView),
          find.byType(MonthView),
          find.byTooltip('Quick add'),
          find.byTooltip('Profile'),
          find.text('Tasks'),
          find.text('Reports'),
        ]) {
          for (final element in view.evaluate()) {
            final rect = tester.getRect(find.byWidget(element.widget));
            expect(safe.expandToInclude(rect), safe, reason: '$mode $view');
          }
        }
      }
    });
  }

  testWidgets('open Duo lines up the top row', (tester) async {
    useDevice(tester, previewDevices[1]);
    await pumpApp(tester);
    final center = tester.getCenter(find.text('December 2026')).dy;
    for (final f in [
      find.byTooltip('Profile'),
      find.text('3 days'),
      find.text('Today'),
      find.byTooltip('Next'),
    ]) {
      expect(tester.getCenter(f).dy, moreOrLessEquals(center, epsilon: 1.5));
    }
  });

  testWidgets('closed Duo keeps the grid out of the status column', (
    tester,
  ) async {
    useDevice(tester, previewDevices[0]);
    await pumpApp(tester);
    expect(find.byType(MonthView), findsNothing);
    expect(
      tester.getRect(find.byType(TimelineView)).right,
      lessThanOrEqualTo(466 - 84),
    );
  });

  // Flutter reports no fold on iOS yet, so both cases have to hold.
  for (final device in [previewDevices[1], previewDevices[2]]) {
    testWidgets('${device.name} leaves the fold empty', (tester) async {
      useDevice(tester, device);
      await pumpApp(tester);
      expect(
        tester.getRect(find.byType(MonthView)).right,
        lessThanOrEqualTo(455.5),
      );
      expect(
        tester.getRect(find.byType(TimelineView)).left,
        greaterThanOrEqualTo(495.5),
      );
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).left,
        greaterThanOrEqualTo(495.5),
      );
    });
  }

  testWidgets('opening the Duo keeps the date and scroll position', (
    tester,
  ) async {
    useDevice(tester, previewDevices[0]);
    final store = await pumpApp(tester);
    store.step(1, CalendarMode.threeDays);
    await tester.pumpAndSettle();
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(TimelineView),
                matching: find.byType(Scrollable),
              )
              .last,
        )
        .position;
    position().jumpTo(200);
    await tester.pump();
    useDevice(tester, previewDevices[1]);
    await tester.pumpAndSettle();
    expect(find.byType(MonthView), findsOneWidget);
    expect(store.selected, DateTime(2026, 12, 20));
    expect(position().pixels, 200);
  });

  testWidgets('add, edit and delete an event', (tester) async {
    useDevice(tester, previewDevices[4]);
    final store = await pumpApp(tester);
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Coffee');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final added = store.items.last;
    expect((added.title, added.start, added.end), ('Coffee', 600, 660));

    await tester.tap(find.textContaining('Coffee'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.items.any((i) => i.title == 'Coffee'), isFalse);
  });

  testWidgets('preview frame switches devices', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    final store = CalendarStore(clock: () => DateTime(2026, 12, 17, 9, 43));
    await tester.pumpWidget(
      CalendarApp(
        store: store,
        frameBuilder: (_, child) => PreviewFrame(child: child!),
      ),
    );
    expect(find.byType(MonthView), findsNothing);
    await tester.tap(find.text('Duo open'));
    await tester.pumpAndSettle();
    expect(find.byType(MonthView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
