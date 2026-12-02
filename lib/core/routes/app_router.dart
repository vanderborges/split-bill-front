import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'navigation_history.dart';

import '../../features/auth/pages/forgot_password_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/register_page.dart';
import '../../features/dashboard/pages/dashboard_page.dart';
import '../../features/events/pages/events_page.dart';
import '../../features/expenses/pages/expenses_page.dart';
import '../../features/groups/pages/groups_page.dart';
import '../../features/groups/pages/invite_page.dart';
import '../../features/notifications/pages/notifications_page.dart';
import '../../features/profile/pages/profile_page.dart';
import '../../features/reports/pages/reports_page.dart';
import '../../features/summary/pages/statement_page.dart';
import '../../features/summary/pages/user_expense_summary_page.dart';
import '../../features/users/pages/users_page.dart';

/// Troca de tela sem animação de slide/fade — usada nas rotas de primeiro
/// nível (as mesmas que aparecem na barra de navegação inferior no
/// celular). Cada uma delas monta seu próprio `AppScaffold`/`NavigationBar`
/// do zero (não há um shell persistente), então a transição padrão do
/// GoRouter fazia a tela inteira — barra incluída — deslizar/desaparecer a
/// cada toque. Sem transição, a barra fica parada no lugar e só o
/// conteúdo e o item selecionado mudam.
CustomTransitionPage<void> _noTransitionPage(Widget child) {
  return CustomTransitionPage<void>(
    child: child,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        child,
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
          path: '/register', builder: (context, state) => const RegisterPage()),
      GoRoute(
          path: '/forgot-password',
          builder: (context, state) => ForgotPasswordPage(
              initialEmail: state.extra is String ? state.extra! as String : '')),
      GoRoute(
          path: '/',
          pageBuilder: (context, state) =>
              _noTransitionPage(const DashboardPage())),
      GoRoute(
          path: '/groups',
          pageBuilder: (context, state) =>
              _noTransitionPage(const GroupsPage())),
      GoRoute(
          path: '/groups/:groupId',
          pageBuilder: (context, state) => _noTransitionPage(
              GroupDetailPage(groupId: state.pathParameters['groupId']!))),
      GoRoute(
          path: '/invite/:inviteId',
          builder: (context, state) =>
              InvitePage(inviteId: state.pathParameters['inviteId']!)),
      GoRoute(
          path: '/events',
          pageBuilder: (context, state) =>
              _noTransitionPage(const EventsPage())),
      GoRoute(
          path: '/expenses',
          pageBuilder: (context, state) => _noTransitionPage(ExpensesPage(
              openBalance: state.uri.queryParameters['view'] == 'saldo'))),
      GoRoute(
          path: '/reports',
          pageBuilder: (context, state) =>
              _noTransitionPage(const ReportsPage())),
      // Extrato (aba): saldo de quem está logado por evento. O extrato
      // completo por período virou "Extrato geral".
      GoRoute(
          path: '/summary',
          pageBuilder: (context, state) =>
              _noTransitionPage(const StatementPage())),
      GoRoute(
          path: '/summary/general',
          pageBuilder: (context, state) =>
              _noTransitionPage(const UserExpenseSummaryPage())),
      GoRoute(
          path: '/users',
          pageBuilder: (context, state) =>
              _noTransitionPage(const UsersPage())),
      // Notificações abre pelo sino da AppBar e também monta a barra
      // inferior: sem transição, a barra não "anda" junto com a tela.
      GoRoute(
          path: '/notifications',
          pageBuilder: (context, state) =>
              _noTransitionPage(const NotificationsPage())),
      GoRoute(
          path: '/profile',
          pageBuilder: (context, state) =>
              _noTransitionPage(const ProfilePage())),
    ],
  );
  // Guarda o caminho de telas pro "voltar" (ver [goBack]).
  router.routerDelegate.addListener(() => navigationHistory
      .record(router.routerDelegate.currentConfiguration.uri.toString()));
  return router;
});
