import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureType;

import 'package:flutter/widgets.dart';

enum LayoutKind {
  /// One column: phones upright, the closed Duo, tablets upright.
  single,

  /// Controls beside the grid: phones and the closed Duo on their side.
  short,

  /// Month and agenda left of the fold, hours right of it.
  twoPane,
}

/// Picks a layout from the window alone, never from the device model, so
/// opening and closing the Duo is just a resize.
class LayoutSpec {
  const LayoutSpec(this.kind, {this.leftWidth = 0, this.gutter = 0});

  final LayoutKind kind;

  /// Width of the left pane, measured from the left edge of the window.
  final double leftWidth;
  final double gutter;

  /// Width of the Duo hinge band, so content stays off the bend even when
  /// the system reports no fold.
  static const minGutter = 40.0;

  static LayoutSpec of(Size size, List<DisplayFeature> features) {
    if (size.height < 500 && size.width > size.height) {
      return const LayoutSpec(LayoutKind.short);
    }
    if (size.width < 840 || size.width < size.height) {
      return const LayoutSpec(LayoutKind.single);
    }
    for (final f in features) {
      final vertical = f.bounds.height >= size.height;
      if (f.type == DisplayFeatureType.fold && vertical) {
        final gutter = math.max(f.bounds.width, minGutter);
        return LayoutSpec(
          LayoutKind.twoPane,
          leftWidth: f.bounds.center.dx - gutter / 2,
          gutter: gutter,
        );
      }
    }
    // Without fold data the middle is the fold on the Duo (951 pt wide).
    // Wider windows keep the left pane at that size.
    final middle = math.min(size.width / 2, 480.0);
    return LayoutSpec(
      LayoutKind.twoPane,
      leftWidth: middle - minGutter / 2,
      gutter: minGutter,
    );
  }
}
