import 'package:flutter/widgets.dart';

/// Tells a main-shell tab when it is brought to the front.
///
/// The shell keeps every tab alive in an IndexedStack, so a tab's data goes
/// stale while another tab (or a screen pushed from it) changes the ledger.
/// [activation] is a new non-negative number each time the tab is selected
/// and -1 while it is hidden.
class ShellTabFocus extends InheritedWidget {
  const ShellTabFocus({
    super.key,
    required this.activation,
    required super.child,
  });

  final int activation;

  static ShellTabFocus? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellTabFocus>();

  @override
  bool updateShouldNotify(ShellTabFocus oldWidget) =>
      oldWidget.activation != activation;
}

/// Calls [onTabShown] each time the enclosing shell tab is selected again.
///
/// Not called for the first build: the state loads its data in initState.
mixin ReloadWhenTabShown<T extends StatefulWidget> on State<T> {
  int? _seenActivation;

  void onTabShown();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final activation = ShellTabFocus.maybeOf(context)?.activation;
    if (activation == null) return;
    if (_seenActivation == null) {
      _seenActivation = activation;
      return;
    }
    if (activation >= 0 && activation != _seenActivation) {
      _seenActivation = activation;
      onTabShown();
    }
  }
}
