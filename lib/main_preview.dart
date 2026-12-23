import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/preview.dart';

/// `flutter run -t lib/main_preview.dart -d macos`
void main() => runApp(
  CalendarApp(frameBuilder: (context, child) => PreviewFrame(child: child!)),
);
