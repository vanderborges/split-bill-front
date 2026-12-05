import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/services/review_prompt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime clock;
  late int requests;
  late bool available;

  ReviewPrompt prompt({bool supported = true}) => ReviewPrompt(
        storage: const FlutterSecureStorage(),
        isSupportedPlatform: supported,
        isAvailable: () async => available,
        request: () async => requests++,
        now: () => clock,
        delay: Duration.zero,
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    clock = DateTime(2026, 12, 4);
    requests = 0;
    available = true;
  });

  test('só pede depois de somar os momentos bons', () async {
    final review = prompt();
    for (var i = 0; i < 5; i++) {
      expect(await review.expenseCreated(), isFalse);
    }
    expect(await review.expenseCreated(), isTrue);
    expect(requests, 1);
  });

  test('pagamento vale o dobro de uma despesa', () async {
    final review = prompt();
    expect(await review.paymentSettled(), isFalse);
    expect(await review.paymentSettled(), isFalse);
    expect(await review.paymentSettled(), isTrue);
  });

  test('não pede de novo antes de 120 dias', () async {
    final review = prompt();
    for (var i = 0; i < 3; i++) {
      await review.paymentSettled();
    }
    clock = clock.add(const Duration(days: 60));
    for (var i = 0; i < 6; i++) {
      expect(await review.paymentSettled(), isFalse);
    }
    clock = clock.add(const Duration(days: 61));
    expect(await review.paymentSettled(), isTrue);
    expect(requests, 2);
  });

  test('fora da loja (indisponível) não gasta a vez', () async {
    final review = prompt();
    available = false;
    for (var i = 0; i < 3; i++) {
      expect(await review.paymentSettled(), isFalse);
    }
    available = true;
    expect(await review.expenseCreated(), isTrue);
  });

  test('web nunca pede', () async {
    final review = prompt(supported: false);
    for (var i = 0; i < 10; i++) {
      expect(await review.paymentSettled(), isFalse);
    }
    expect(requests, 0);
  });

  test('teste do Perfil pede na hora e zera pontos e prazo', () async {
    final review = prompt();
    for (var i = 0; i < 3; i++) {
      await review.paymentSettled();
    }
    expect(requests, 1);
    expect(await review.debugAskNow(), contains('Pedido enviado ao sistema'));
    expect(requests, 2);
    // Prazo zerado: com 6 pontos pede de novo, mesmo antes dos 120 dias.
    for (var i = 0; i < 3; i++) {
      await review.paymentSettled();
    }
    expect(requests, 3);
  });
}
