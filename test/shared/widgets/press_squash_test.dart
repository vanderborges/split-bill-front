import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/widgets/press_squash.dart';

void main() {
  testWidgets('achata ao pressionar, volta ao soltar e o toque passa',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: PressSquash(
          child:
              ElevatedButton(onPressed: () => taps++, child: const Text('+')),
        ),
      ),
    ));
    Matrix4 transform() => tester
        .widget<Transform>(find.descendant(
            of: find.byType(PressSquash), matching: find.byType(Transform)))
        .transform;

    final gesture = await tester.startGesture(tester.getCenter(find.text('+')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(transform().getRow(1)[1], lessThan(0.9));
    expect(transform().getRow(0)[0], greaterThan(1.05));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(transform().getRow(1)[1], closeTo(1, 0.001));
    expect(taps, 1);
  });
}
