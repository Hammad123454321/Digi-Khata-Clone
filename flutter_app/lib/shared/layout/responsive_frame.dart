import 'package:flutter/material.dart';

/// Widest the app is laid out on a desktop browser or tablet.
const double kMaxAppWidth = 1100;

/// From this width the main shell swaps the bottom tab bar for a side rail.
const double kSideNavBreakpoint = 840;

/// Keeps the phone-first layout from stretching across a wide screen.
///
/// Above [kMaxAppWidth] the app is centred in a column of that width on a
/// neutral backdrop, and everything inside sees that width as the screen
/// size, so layouts that divide the screen width still add up.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= kMaxAppWidth) return child;

    final theme = Theme.of(context);
    return ColoredBox(
      color: Color.alphaBlend(
        theme.colorScheme.primary.withValues(alpha: 0.04),
        theme.colorScheme.surfaceContainerHighest,
      ),
      child: Center(
        child: SizedBox(
          width: kMaxAppWidth,
          child: Material(
            elevation: 2,
            child: MediaQuery(
              data: media.copyWith(
                size: Size(kMaxAppWidth, media.size.height),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
