import 'package:material_ui/material_ui.dart';

import 'home.dart';
import 'model.dart';
import 'theme.dart';

class CalendarApp extends StatefulWidget {
  const CalendarApp({super.key, this.store, this.frameBuilder});

  final CalendarStore? store;

  /// Lets the preview wrap the whole app, sheets and dialogs included.
  final TransitionBuilder? frameBuilder;

  @override
  State<CalendarApp> createState() => _CalendarAppState();
}

class _CalendarAppState extends State<CalendarApp> {
  late final CalendarStore _store = widget.store ?? CalendarStore();

  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Duo Calendar',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(AppTheme.dark),
    builder: (context, child) {
      final content = MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: child!,
      );
      return widget.frameBuilder?.call(context, content) ?? content;
    },
    home: HomePage(store: _store),
  );
}
