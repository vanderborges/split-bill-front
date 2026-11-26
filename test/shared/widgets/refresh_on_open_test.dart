import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/widgets/pull_to_refresh.dart';

var _fetches = 0;
final _data = FutureProvider<int>((ref) async => ++_fetches);

class _Screen extends ConsumerWidget {
  const _Screen();

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshOnOpen(
        providers: [_data],
        child: Text(ref.watch(_data).when(
              data: (value) => 'busca $value',
              loading: () => 'carregando',
              error: (_, __) => 'erro',
            )),
      );
}

void main() {
  setUp(() => _fetches = 0);

  testWidgets('1ª vez busca uma vez só; voltar à tela busca de novo',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    Future<void> open(Widget body) => tester.pumpWidget(
        UncontrolledProviderScope(
            container: container,
            child: MaterialApp(home: Scaffold(body: body))));

    await open(const _Screen());
    await tester.pumpAndSettle();
    expect(_fetches, 1);
    expect(find.text('busca 1'), findsOneWidget);

    // Foi para outra tela (ex.: lançar despesa) e voltou.
    await open(const SizedBox());
    await open(const _Screen());
    // O que estava guardado aparece na hora, sem "carregando".
    expect(find.text('busca 1'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_fetches, 2);
    expect(find.text('busca 2'), findsOneWidget);
  });
}
