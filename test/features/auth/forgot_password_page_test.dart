import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:split_bill_front/features/auth/pages/forgot_password_page.dart';
import 'package:split_bill_front/features/auth/services/auth_repository.dart';

class _FakeAuth extends AuthRepository {
  _FakeAuth() : super(Dio(), const FlutterSecureStorage());

  final requested = <String>[];
  final resets = <String>[];
  Object? resetError;

  @override
  Future<void> requestPasswordReset(String email) async => requested.add(email);

  @override
  Future<void> resetForgottenPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (resetError != null) {
      throw resetError!;
    }
    resets.add('$email|$code|$newPassword');
  }
}

Future<_FakeAuth> _open(WidgetTester tester) async {
  final auth = _FakeAuth();
  final router = GoRouter(initialLocation: '/forgot-password', routes: [
    GoRoute(
        path: '/login',
        builder: (_, __) => const Scaffold(body: Text('LOGIN'))),
    GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordPage(initialEmail: 'a@b.com')),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _fill(WidgetTester tester, String confirm) async {
  await tester.enterText(find.byKey(const ValueKey('reset-code')), '123456');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Nova senha'), 'nova123');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar senha'), confirm);
  await tester.ensureVisible(find.text('Salvar nova senha'));
  await tester.tap(find.text('Salvar nova senha'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pede o código, troca a senha e volta pro login', (tester) async {
    final auth = await _open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pump();
    await tester.pump();
    expect(auth.requested, ['a@b.com']);
    expect(find.text('Reenviar código em 60s'), findsOneWidget);

    await _fill(tester, 'nova123');
    expect(auth.resets, ['a@b.com|123456|nova123']);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('reenviar só libera depois de 60s', (tester) async {
    final auth = await _open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.ensureVisible(find.text('Reenviar código'));
    await tester.tap(find.text('Reenviar código'));
    await tester.pump();
    expect(auth.requested.length, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('senhas diferentes não são enviadas', (tester) async {
    final auth = await _open(tester);
    await tester.tap(find.text('Já tenho um código'));
    await tester.pumpAndSettle();
    expect(auth.requested, isEmpty);
    await _fill(tester, 'outra123');
    expect(auth.resets, isEmpty);
    expect(find.text('As senhas não conferem'), findsOneWidget);
  });

  testWidgets('código errado mostra a mensagem do servidor', (tester) async {
    final auth = await _open(tester);
    final options = RequestOptions();
    auth.resetError = DioException(
      requestOptions: options,
      response: Response(
          requestOptions: options,
          data: {'message': 'Código inválido ou vencido.'}),
    );
    await tester.tap(find.text('Já tenho um código'));
    await tester.pumpAndSettle();
    await _fill(tester, 'nova123');
    expect(find.text('Código inválido ou vencido.'), findsOneWidget);
    expect(find.text('LOGIN'), findsNothing);
  });

  testWidgets('voltar do Android: código -> e-mail -> login', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Já tenho um código'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Enviar código'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
