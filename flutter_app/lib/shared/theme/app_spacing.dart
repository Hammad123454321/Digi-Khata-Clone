import 'package:flutter/widgets.dart';

/// Design spacing tokens. Prefer these over ad-hoc literals so screens stay
/// visually consistent.
class AppSpacing {
  AppSpacing._();

  /// 4 — hairline gaps inside dense rows.
  static const double xs = 4;

  /// 8 — between closely-related elements.
  static const double sm = 8;

  /// 12 — between cards / list items.
  static const double md = 12;

  /// 16 — default screen / section padding.
  static const double lg = 16;

  /// 20 — between major sections.
  static const double xl = 20;

  /// 24 — page-level padding for centered/empty states.
  static const double xxl = 24;

  // Common EdgeInsets shortcuts.
  static const EdgeInsets screen = EdgeInsets.all(lg);
  static const EdgeInsets card = EdgeInsets.all(md);
  static const EdgeInsets gapMd = EdgeInsets.only(bottom: md);

  /// Vertical gap of [height].
  static SizedBox vGap(double height) => SizedBox(height: height);

  /// Horizontal gap of [width].
  static SizedBox hGap(double width) => SizedBox(width: width);
}
