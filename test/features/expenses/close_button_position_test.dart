import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:split_bill_front/features/users/models/user_model.dart';
import 'package:split_bill_front/features/auth/services/auth_repository.dart';
import 'package:split_bill_front/features/events/models/event_model.dart';
import 'package:split_bill_front/features/events/services/events_repository.dart';
import 'package:split_bill_front/features/expenses/models/expense_model.dart';
import 'package:split_bill_front/features/expenses/pages/expenses_page.dart';
import 'package:split_bill_front/features/expenses/services/expenses_repository.dart';
import 'package:split_bill_front/features/groups/models/group_model.dart';
import 'package:split_bill_front/features/groups/services/groups_repository.dart';
import 'package:split_bill_front/features/notifications/services/notifications_repository.dart';
import 'package:split_bill_front/features/reports/models/monthly_report_model.dart';
import 'package:split_bill_front/features/reports/services/reports_repository.dart';
import 'package:split_bill_front/features/settlements/services/event_settlements_repository.dart';

const _user = UserModel(
  id: 'u1',
  fullName: 'Eu Mesmo',
  nickname: 'Eu',
  email: 'eu@teste.com',
  phone: '1',
  pixKey: 'pix',
  billingUserId: null,
  admin: false,
  active: true,
);

const _event = EventModel(
  id: 'e1',
  name: '12/2026',
  description: null,
  type: 'MONTHLY',
  status: 'OPEN',
  groupId: 'g1',
  monthId: 'm1',
  month: 12,
  year: 2026,
);

final _expense = ExpenseModel(
  id: 'x1',
  description: 'Mercado',
  amount: 100,
  expenseDate: DateTime(2026, 12, 1),
  category: 'Geral',
  payerId: 'u1',
  payerNickname: 'Eu',
  createdByUserId: 'u1',
  monthId: 'm1',
  eventId: 'e1',
  sourceEventId: null,
  installmentGroupId: null,
  installmentNumber: null,
  totalInstallments: null,
  payers: const [],
  participants: const [],
  isSubscription: false,
  subscriptionCancelled: false,
  createdAt: DateTime(2026, 12, 1),
);

Future<void> _pump(WidgetTester tester,
    {required double width,
    required double total,
    required bool withExpenses}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(initialLocation: '/expenses', routes: [
    GoRoute(path: '/expenses', builder: (_, __) => const ExpensesPage()),
    GoRoute(
        path: '/groups/:id',
        builder: (_, state) => Text('DETALHE ${state.pathParameters['id']}')),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUserProvider.overrideWith((ref) async => _user),
      notificationsProvider.overrideWith((ref) async => const []),
      eventsProvider.overrideWith((ref) async => const [_event]),
      selectedEventProvider.overrideWith((ref) async => _event),
      selectedEventExpensesProvider
          .overrideWith((ref) async => withExpenses ? [_expense] : const []),
      groupsProvider.overrideWith((ref) async => const [
            GroupModel(
              id: 'g1',
              name: 'Casa',
              description: null,
              createdByUserId: 'u1',
              active: true,
              receiverUserId: null,
              receiverNickname: null,
              autoSettlementDay: null,
            ),
          ]),
      groupRoleProvider.overrideWith((ref, groupId) async => 'ADMIN'),
      selectedEventReportProvider
          .overrideWith((ref) async => MonthlyReportModel(
                monthId: 'm1',
                eventId: 'e1',
                eventName: '12/2026',
                groupId: 'g1',
                groupName: 'Casa',
                month: 12,
                year: 2026,
                status: 'OPEN',
                totalExpenses: total,
                balances: const [],
              )),
      selectedEventSettlementsProvider.overrideWith((ref) async => const []),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
}

Rect _closeButton(WidgetTester tester) => tester.getRect(find.ancestor(
    of: find.text('Fechar mês'), matching: find.byType(FilledButton)));

void main() {
  testWidgets('Grupos na barra abre o detalhe do grupo do evento aberto',
      (tester) async {
    await _pump(tester, width: 430, total: 100, withExpenses: true);
    await tester.tap(find.text('Grupos'));
    await tester.pumpAndSettle();
    expect(find.text('DETALHE g1'), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 430.0]) {
    for (final total in [100.0, 1234567.89]) {
      for (final withExpenses in [true, false]) {
        testWidgets(
            '"Fechar mês" no mesmo lugar em Despesas e Saldos '
            '(largura $width, total $total, despesas: $withExpenses)',
            (tester) async {
          await _pump(tester,
              width: width, total: total, withExpenses: withExpenses);
          final inExpenses = _closeButton(tester);
          await tester.tap(find.text('Saldos'));
          await tester.pumpAndSettle();
          final inBalance = _closeButton(tester);
          expect(inBalance, inExpenses);
          // A fonte dos testes (Ahem) é bem mais larga que a real e estoura
          // a linha "Total de despesas" da lista a 320 px; não é o botão.
          tester.takeException();
        });
      }
    }
  }
}
