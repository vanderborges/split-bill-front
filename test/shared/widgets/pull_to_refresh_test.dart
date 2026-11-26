import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/widgets/pull_to_refresh.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
        'puxar para baixo atualiza mesmo com a lista curta (${platform.name})',
        (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      var refreshes = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PullToRefresh(
            edgeOffset: 120,
            onRefresh: () async => refreshes++,
            child: ListView(
              physics: refreshPhysics,
              padding: const EdgeInsets.only(top: 120),
              children: const [ListTile(title: Text('Um grupo só'))],
            ),
          ),
        ),
      ));

      await tester.fling(find.text('Um grupo só'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(refreshes, 1);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('erro ao atualizar não estoura (a tela mostra o erro)',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PullToRefresh(
          onRefresh: () async => throw Exception('sem rede'),
          child: ListView(
            physics: refreshPhysics,
            children: const [ListTile(title: Text('Evento'))],
          ),
        ),
      ),
    ));

    await tester.fling(find.text('Evento'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
