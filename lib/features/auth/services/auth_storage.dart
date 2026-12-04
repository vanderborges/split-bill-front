import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const authTokenKey = 'split_bill_auth_token';

/// iOS: o padrão do plugin (`unlocked`) só deixa ler com o aparelho
/// desbloqueado. O iOS abre o app em segundo plano com a tela bloqueada
/// (pré-carregamento, push) e aí a leitura do token falhava: o auto-login
/// caía no login e a pessoa tinha que entrar de novo. `first_unlock` lê
/// depois do primeiro desbloqueio desde que o aparelho ligou. Os itens
/// gravados antes passam para o novo acesso em
/// [AuthRepository.migrateKeychainAccess] (a leitura ignora o acesso).
const secureStorageOptions = IOSOptions(
  accessibility: KeychainAccessibility.first_unlock,
);

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage(iOptions: secureStorageOptions);
});

/// Marca que os itens já foram regravados com [secureStorageOptions].
const keychainMigratedKey = 'split_bill_keychain_first_unlock';

/// "Manter conectado": quando `'true'`, o app entra direto com o token
/// salvo ao abrir, sem passar pela tela de login (o token vale 30 dias no
/// backend). Fica salvo mesmo depois do logout, só pra lembrar a escolha
/// no checkbox.
const rememberMeKey = 'split_bill_remember_me';

/// Sessão guardada pro "Entrar com biometria": continua salva depois do
/// "Sair" (que só tranca o app), então a biometria segue disponível. Some
/// ao trocar de conta (o login novo sobrescreve), ao excluir a conta ou
/// quando a sessão vence/é recusada (30 dias depois do login com senha).
const biometricTokenKey = 'split_bill_biometric_token';
