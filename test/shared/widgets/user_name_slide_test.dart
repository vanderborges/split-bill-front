import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/widgets/app_scaffold.dart';

Widget _app(bool visible) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              UserNameSlide(
                visible: visible,
                child: const SizedBox(key: Key('nome'), width: 80, height: 20),
              ),
            ],
          ),
        ),
      ),
    );

double _width(WidgetTester tester) =>
    tester.getSize(find.byType(UserNameSlide)).width;

void main() {
  setUp(UserNameSlide.resetLastVisible);

  testWidgets('sem o apelido, começa aberto e encolhe deslizando',
      (tester) async {
    await tester.pumpWidget(_app(false));
    expect(_width(tester), 80);
    await tester.pump(UserNameSlide.duration ~/ 2);
    final middle = _width(tester);
    expect(middle, greaterThan(0));
    expect(middle, lessThan(80));
    await tester.pumpAndSettle();
    expect(_width(tester), 0);
  });

  testWidgets('com o apelido, fica parado no tamanho cheio', (tester) async {
    await tester.pumpWidget(_app(true));
    await tester.pumpAndSettle();
    expect(_width(tester), 80);
  });

  testWidgets('saindo de Notificações, a tela seguinte cresce o apelido',
      (tester) async {
    await tester.pumpWidget(_app(false));
    await tester.pumpAndSettle();
    expect(_width(tester), 0);
    // Outra tela monta a própria barra (widget novo, com o apelido).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(true));
    expect(_width(tester), 0);
    await tester.pump(UserNameSlide.duration ~/ 2);
    expect(_width(tester), greaterThan(0));
    await tester.pumpAndSettle();
    expect(_width(tester), 80);
  });
}
