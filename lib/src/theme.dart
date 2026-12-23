import 'package:material_ui/material_ui.dart';

/// Colors and text styles of the calendar. Widgets read them through
/// `context.look`, so another theme is another [AppTheme] value.
class AppTheme extends ThemeExtension<AppTheme> {
  const AppTheme({
    required this.background,
    required this.card,
    required this.raised,
    required this.selected,
    required this.line,
    required this.text,
    required this.inverse,
    required this.muted,
    required this.event,
    required this.eventDetail,
    required this.habit,
    required this.accent,
    required this.alert,
  });

  static const dark = AppTheme(
    background: Color(0xFF0B0B0C),
    card: Color(0xFF121214),
    raised: Color(0xFF1D1D20),
    selected: Color(0xFF34343A),
    line: Color(0xFF29292D),
    text: Color(0xFFF5F5F7),
    inverse: Color(0xFF000000),
    muted: Color(0xFF9A9AA2),
    event: Color(0xFF4A4A50),
    eventDetail: Color(0xFFD0D0D6),
    habit: Color(0xFF17645A),
    accent: Color(0xFF3DB9A6),
    alert: Color(0xFFFF5A52),
  );

  final Color background;
  final Color card;
  final Color raised;
  final Color selected;
  final Color line;
  final Color text;

  /// Text and icons on top of [text], [accent] or [alert].
  final Color inverse;
  final Color muted;
  final Color event;
  final Color eventDetail;
  final Color habit;
  final Color accent;
  final Color alert;

  TextStyle get title =>
      const TextStyle(fontSize: 24, fontWeight: FontWeight.w700);
  TextStyle get section =>
      const TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  TextStyle get control =>
      const TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
  TextStyle get hint => TextStyle(color: muted);
  TextStyle get subtitle => TextStyle(fontSize: 13, color: muted);
  TextStyle get caption => TextStyle(fontSize: 12, color: muted);
  TextStyle get small => TextStyle(fontSize: 11, color: muted);

  @override
  AppTheme copyWith({
    Color? background,
    Color? card,
    Color? raised,
    Color? selected,
    Color? line,
    Color? text,
    Color? inverse,
    Color? muted,
    Color? event,
    Color? eventDetail,
    Color? habit,
    Color? accent,
    Color? alert,
  }) => AppTheme(
    background: background ?? this.background,
    card: card ?? this.card,
    raised: raised ?? this.raised,
    selected: selected ?? this.selected,
    line: line ?? this.line,
    text: text ?? this.text,
    inverse: inverse ?? this.inverse,
    muted: muted ?? this.muted,
    event: event ?? this.event,
    eventDetail: eventDetail ?? this.eventDetail,
    habit: habit ?? this.habit,
    accent: accent ?? this.accent,
    alert: alert ?? this.alert,
  );

  @override
  AppTheme lerp(AppTheme? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTheme(
      background: mix(background, other.background),
      card: mix(card, other.card),
      raised: mix(raised, other.raised),
      selected: mix(selected, other.selected),
      line: mix(line, other.line),
      text: mix(text, other.text),
      inverse: mix(inverse, other.inverse),
      muted: mix(muted, other.muted),
      event: mix(event, other.event),
      eventDetail: mix(eventDetail, other.eventDetail),
      habit: mix(habit, other.habit),
      accent: mix(accent, other.accent),
      alert: mix(alert, other.alert),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppTheme get look => Theme.of(this).extension<AppTheme>()!;
}

ThemeData buildTheme(AppTheme look) => ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: look.background,
  colorScheme: ColorScheme.dark(
    primary: look.accent,
    onPrimary: look.inverse,
    surface: look.raised,
    onSurface: look.text,
    error: look.alert,
  ),
  extensions: [look],
);
