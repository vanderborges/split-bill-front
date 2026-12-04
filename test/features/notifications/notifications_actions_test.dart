import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:split_bill_front/features/auth/services/auth_repository.dart';
import 'package:split_bill_front/features/notifications/models/notification_model.dart';
import 'package:split_bill_front/features/notifications/pages/notifications_page.dart';
import 'package:split_bill_front/features/notifications/services/notifications_repository.dart';

class _FakeNotifications extends NotificationsRepository {
  _FakeNotifications() : super(Dio());

  final items = <String, bool>{'a': false, 'b': false, 'c': true};
  final deleted = <String>[];

  @override
  Future<List<NotificationModel>> list() async => [
        for (final entry in items.entries)
          NotificationModel(
            id: entry.key,
            eventId: null,
            eventName: null,
            message: 'Aviso ${entry.key}',
            createdAt: DateTime(2026, 12, 4, 10),
            readAt: entry.value ? DateTime(2026, 12, 4, 11) : null,
            pixKey: null,
            receiverName: null,
          ),
      ];

  @override
  Future<void> markAsRead(String id) async => items[id] = true;

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    items.remove(id);
  }
}

Future<_FakeNotifications> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = _FakeNotifications();
  final router = GoRouter(initialLocation: '/notifications', routes: [
    GoRoute(path: '/', builder: (_, __) => const Text('inicio')),
    GoRoute(
        path: '/notifications', builder: (_, __) => const NotificationsPage()),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUserProvider.overrideWith((ref) async => null),
      notificationsRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('tocar no sino marca como lida sem abrir nada', (tester) async {
    final repository = await _open(tester);
    await tester.tap(find.byTooltip('Marcar como lida').first);
    await tester.pumpAndSettle();
    expect(repository.items['a'], isTrue);
    expect(find.text('Aviso a'), findsOneWidget);
  });

  testWidgets('marcar todas como lidas', (tester) async {
    final repository = await _open(tester);
    await tester.tap(find.byTooltip('Marcar todas como lidas'));
    await tester.pumpAndSettle();
    expect(repository.items.values, everyElement(isTrue));
    expect(find.byTooltip('Marcar todas como lidas'), findsNothing);
  });

  testWidgets('arrastar mostra "Marcar como lida" e "Excluir"', (tester) async {
    final repository = await _open(tester);
    await tester.drag(find.text('Aviso b'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Excluir'), findsOneWidget);
    await tester.tap(find.text('Marcar como lida'));
    await tester.pumpAndSettle();
    expect(repository.items['b'], isTrue);

    await tester.drag(find.text('Aviso c'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Marcar como lida'), findsNothing);
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();
    expect(repository.deleted, ['c']);
  });
}
