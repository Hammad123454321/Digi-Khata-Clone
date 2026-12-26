import 'package:enshaal_khata/shared/layout/responsive_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<double> seenWidth(WidgetTester tester, double screenWidth) async {
    tester.view.physicalSize = Size(screenWidth, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late double width;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ResponsiveFrame(child: child!),
        home: Builder(
          builder: (context) {
            width = MediaQuery.sizeOf(context).width;
            return const Scaffold(body: Text('content'));
          },
        ),
      ),
    );
    return width;
  }

  testWidgets('a phone keeps its full width', (tester) async {
    expect(await seenWidth(tester, 400), 400);
  });

  testWidgets('a desktop window lays the app out at the max width', (
    tester,
  ) async {
    expect(await seenWidth(tester, 1920), kMaxAppWidth);
    expect(tester.getSize(find.byType(Scaffold)).width, kMaxAppWidth);
    final left = tester.getTopLeft(find.byType(Scaffold)).dx;
    expect(left, (1920 - kMaxAppWidth) / 2);
  });
}
