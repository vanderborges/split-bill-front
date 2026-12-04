import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/features/events/services/events_repository.dart';
import 'package:split_bill_front/features/groups/services/groups_repository.dart';
import 'package:split_bill_front/features/reports/pages/reports_page.dart';
import 'package:split_bill_front/features/summary/pages/statement_page.dart';

/// Abre o Extrato vindo de [previous] com o grupo g1 / evento e1 escolhidos.
Future<ProviderContainer> _enter(WidgetTester tester, String? previous) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(selectedGroupIdProvider.notifier).state = 'g1';
  container.read(selectedEventIdProvider.notifier).state = 'e1';
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      home: Consumer(builder: (context, ref, _) {
        return TextButton(
          onPressed: () => applyStatementEntry(ref, previous),
          child: const Text('entrar'),
        );
      }),
    ),
  ));
  await tester.tap(find.text('entrar'));
  return container;
}

void main() {
  testWidgets('fora de um grupo: todos os grupos e todos os eventos',
      (tester) async {
    for (final previous in ['/', '/groups', '/events', '/profile', null]) {
      final container = await _enter(tester, previous);
      expect(container.read(selectedGroupIdProvider), isNull,
          reason: previous);
      expect(container.read(statementAllEventsProvider), isTrue);
    }
  });

  testWidgets('vindo de um grupo mantém grupo e evento', (tester) async {
    for (final previous in [
      '/groups/g1',
      '/expenses',
      '/expenses?view=saldo'
    ]) {
      final container = await _enter(tester, previous);
      expect(container.read(selectedGroupIdProvider), 'g1');
      expect(container.read(selectedEventIdProvider), 'e1');
      expect(container.read(statementAllEventsProvider), isFalse);
    }
  });

  testWidgets('voltando do Extrato geral não mexe em nada', (tester) async {
    final container = await _enter(tester, '/summary/general');
    expect(container.read(selectedGroupIdProvider), 'g1');
    expect(container.read(selectedEventIdProvider), 'e1');
  });
}
