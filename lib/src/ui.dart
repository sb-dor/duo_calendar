import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Keeps a page inside the safe area, and off the edges where the system
/// reserves nothing.
class PagePadding extends StatelessWidget {
  const PagePadding({super.key, this.compact = false, required this.child});

  /// For short windows, which have no height to spare at the top.
  final bool compact;
  final Widget child;

  static const _side = 12.0;

  /// Distance from the window edge to the page content.
  static double leftOf(BuildContext context) =>
      math.max(MediaQuery.paddingOf(context).left, _side);

  @override
  Widget build(BuildContext context) => SafeArea(
    // 18 centers the top row on the clock of the open Duo.
    minimum: EdgeInsets.fromLTRB(_side, compact ? _side : 18, _side, _side),
    // Keeps the page still while the keyboard is up.
    maintainBottomViewPadding: true,
    child: child,
  );
}

/// Space between neighbours in a row or a column.
class Gap extends StatelessWidget {
  const Gap({super.key}) : _size = 12;
  const Gap.small({super.key}) : _size = 8;

  final double _size;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: _size);
}

/// Outlined surface: a card that holds a view, or a pill that holds buttons.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child})
    : _pill = false,
      padding = null,
      height = null;

  const Panel.pill({super.key, this.padding, this.height, required this.child})
    : _pill = true;

  final bool _pill;
  final EdgeInsets? padding;
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    return Container(
      height: height,
      padding: padding,
      clipBehavior: _pill ? Clip.none : Clip.antiAlias,
      decoration: BoxDecoration(
        color: _pill ? look.raised : look.card,
        borderRadius: BorderRadius.circular(_pill ? 30 : 18),
        border: Border.all(color: look.line),
      ),
      child: child,
    );
  }
}

/// Rounded colored surface that reacts to taps.
class TapSurface extends StatelessWidget {
  const TapSurface({
    super.key,
    required this.color,
    required this.radius,
    required this.onTap,
    this.onLongPress,
    required this.child,
  });

  final Color color;
  final double radius;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, onLongPress: onLongPress, child: child),
  );
}

/// One of several choices in a [Panel.pill], filled when it is the current one.
class PillOption extends StatelessWidget {
  const PillOption({
    super.key,
    required this.selected,
    required this.radius,
    required this.onTap,
    required this.builder,
  });

  final bool selected;
  final double radius;
  final VoidCallback onTap;

  /// Gets the color for text and icons.
  final Widget Function(Color color) builder;

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    return Semantics(
      selected: selected,
      button: true,
      child: TapSurface(
        color: selected ? look.selected : Colors.transparent,
        radius: radius,
        onTap: onTap,
        child: builder(selected ? look.text : look.muted),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, this.tooltip, this.onPressed, {super.key});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: look.card,
        side: BorderSide(color: look.line),
      ),
    );
  }
}
