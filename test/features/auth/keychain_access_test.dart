import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/features/auth/pages/login_page.dart';
import 'package:split_bill_front/features/auth/services/auth_repository.dart';
import 'package:split_bill_front/features/auth/services/auth_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('iOS: token legível depois do primeiro desbloqueio', () {
    expect(secureStorageOptions.toMap()['accessibility'], 'first_unlock');
  });

  test('regrava as chaves salvas antes, uma vez só, sem perder o login',
      () async {
    FlutterSecureStorage.setMockInitialValues({
      authTokenKey: 'sessao',
      biometricTokenKey: 'sessao',
      rememberMeKey: 'true',
    });
    const storage = FlutterSecureStorage(iOptions: secureStorageOptions);
    final auth = AuthRepository(Dio(), storage);

    await auth.migrateKeychainAccess();
    await auth.migrateKeychainAccess();

    expect(await auth.token(), 'sessao');
    expect(await auth.biometricToken(), 'sessao');
    expect(await auth.rememberMe(), isTrue);
    expect(await storage.read(key: keychainMigratedKey), 'true');
  });

  testWidgets('app aberto em segundo plano espera vir para a frente',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    var done = false;
    waitForForeground().then((_) => done = true);
    await tester.pump(const Duration(seconds: 5));
    expect(done, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(done, isTrue);
  });
}
