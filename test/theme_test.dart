import 'package:duo_calendar/src/home.dart';
import 'package:duo_calendar/src/model.dart';
import 'package:duo_calendar/src/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('another theme recolors every screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(951, 669);
    addTearDown(tester.view.reset);
    const dark = AppTheme.dark;
    final other = dark.copyWith(
      background: const Color(0xFF000101),
      card: const Color(0xFF000102),
      raised: const Color(0xFF000103),
      selected: const Color(0xFF000104),
      line: const Color(0xFF000105),
      text: const Color(0xFF000106),
      muted: const Color(0xFF000107),
      event: const Color(0xFF000108),
      eventDetail: const Color(0xFF000109),
      habit: const Color(0xFF00010A),
      accent: const Color(0xFF00010B),
      alert: const Color(0xFF00010C),
    );
    final old = {
      dark.background,
      dark.card,
      dark.raised,
      dark.selected,
      dark.line,
      dark.text,
      dark.muted,
      dark.event,
      dark.eventDetail,
      dark.habit,
      dark.accent,
      dark.alert,
    };
    final store = CalendarStore(clock: () => DateTime(2026, 12, 17, 9, 43));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(other),
        home: HomePage(store: store),
      ),
    );
    for (final tab in ['Calendar', 'Tasks', 'Rhythm', 'Budget']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      final used = <Color?>{};
      for (final o in tester.allRenderObjects) {
        if (o is RenderDecoratedBox && o.decoration is BoxDecoration) {
          final box = o.decoration as BoxDecoration;
          used.add(box.color);
          if (box.border case final Border border) {
            used.addAll([border.left.color, border.bottom.color]);
          }
        } else if (o is RenderPhysicalShape) {
          used.add(o.color);
        } else if (o is RenderPhysicalModel) {
          used.add(o.color);
        } else if (o is RenderParagraph) {
          o.text.visitChildren((span) {
            used.add(span.style?.color);
            return true;
          });
        }
      }
      expect(used, contains(other.raised), reason: tab);
      expect(used.intersection(old), isEmpty, reason: tab);
    }
  });
}
