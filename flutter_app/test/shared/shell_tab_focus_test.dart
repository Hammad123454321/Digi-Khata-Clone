import 'package:enshaal_khata/shared/layout/shell_tab_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe extends StatefulWidget {
  const _Probe(this.onShown);

  final VoidCallback onShown;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with ReloadWhenTabShown {
  @override
  void onTabShown() => widget.onShown();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// Two tabs in an IndexedStack, wired the way MainShell wires them.
class _Shell extends StatefulWidget {
  const _Shell({required this.onFirstShown, required this.onSecondShown});

  final VoidCallback onFirstShown;
  final VoidCallback onSecondShown;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int index = 0;
  int activation = 0;

  void select(int value) {
    if (value == index) return;
    setState(() {
      index = value;
      activation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [_Probe(widget.onFirstShown), _Probe(widget.onSecondShown)];
    return IndexedStack(
      index: index,
      children: [
        for (var i = 0; i < tabs.length; i++)
          ShellTabFocus(
            activation: i == index ? activation : -1,
            child: tabs[i],
          ),
      ],
    );
  }
}

void main() {
  testWidgets('a tab reloads each time it is brought back, not on first build',
      (tester) async {
    var first = 0;
    var second = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Shell(
          onFirstShown: () => first++,
          onSecondShown: () => second++,
        ),
      ),
    );
    expect((first, second), (0, 0));

    final shell = tester.state<_ShellState>(find.byType(_Shell));

    shell.select(1);
    await tester.pump();
    expect((first, second), (0, 1));

    shell.select(0);
    await tester.pump();
    expect((first, second), (1, 1));

    shell.select(1);
    await tester.pump();
    expect((first, second), (1, 2));
  });

  testWidgets('reselecting the visible tab does not reload it', (tester) async {
    var first = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Shell(onFirstShown: () => first++, onSecondShown: () {}),
      ),
    );
    tester.state<_ShellState>(find.byType(_Shell)).select(0);
    await tester.pump();
    expect(first, 0);
  });
}
