import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_review/in_app_review.dart';

import '../../features/auth/services/auth_storage.dart';

/// ID numérico do app na App Store (App Store Connect > Informações do
/// app > Apple ID). Sem ele, o link "Avaliar o app" não aparece no iPhone.
const appStoreId = '6814859295';

/// Pedido de avaliação na loja (janela do próprio sistema: iOS
/// `requestReview`, Android In-App Review). Só pede depois de momentos bons
/// somarem [pointsToAsk] pontos e no máximo uma vez a cada [minInterval].
/// O sistema ainda decide se mostra (Apple: até 3 vezes por ano) e não diz
/// se mostrou nem a nota. Só funciona com o app instalado pela loja.
/// Regra das lojas: nunca perguntar antes "está gostando?".
class ReviewPrompt {
  ReviewPrompt({
    required this.storage,
    required this.isSupportedPlatform,
    required this.isAvailable,
    required this.request,
    DateTime Function()? now,
    this.delay = const Duration(seconds: 2),
  }) : now = now ?? DateTime.now;

  static const pointsToAsk = 6;
  static const minInterval = Duration(days: 120);
  static const pointsKey = 'split_bill_review_points';
  static const lastAskedKey = 'split_bill_review_last_asked';

  final FlutterSecureStorage storage;
  final bool isSupportedPlatform;
  final Future<bool> Function() isAvailable;
  final Future<void> Function() request;
  final DateTime Function() now;

  /// Espera a tela assentar (form fechando, aviso aparecendo) antes de abrir.
  final Duration delay;

  /// Despesa nova lançada.
  Future<bool> expenseCreated() => _record(1);

  /// Pagamento informado/confirmado ou evento concluído.
  Future<bool> paymentSettled() => _record(2);

  /// Só para teste (link do Perfil em modo de desenvolvimento): zera pontos
  /// e prazo e pede a janela na hora, sem esperar. Devolve o que aconteceu
  /// para mostrar na tela - o sistema não diz se mostrou.
  Future<String> debugAskNow() async {
    if (!isSupportedPlatform) {
      return 'Só funciona no app de Android/iPhone.';
    }
    try {
      await storage.delete(key: pointsKey);
      await storage.delete(key: lastAskedKey);
      final available = await isAvailable();
      await request();
      return available
          ? 'Pedido enviado ao sistema (pontos e prazo zerados).'
          : 'Pedido enviado, mas o sistema disse que a loja não está '
              'disponível aqui - a janela não deve aparecer.';
    } catch (error) {
      return 'Erro ao pedir avaliação: $error';
    }
  }

  /// Devolve true se pediu a janela ao sistema. Nunca lança erro.
  Future<bool> _record(int points) async {
    if (!isSupportedPlatform) {
      return false;
    }
    try {
      final total =
          (int.tryParse(await storage.read(key: pointsKey) ?? '') ?? 0) +
              points;
      await storage.write(key: pointsKey, value: '$total');
      if (total < pointsToAsk) {
        return false;
      }
      final lastAsked =
          int.tryParse(await storage.read(key: lastAskedKey) ?? '');
      if (lastAsked != null &&
          now().difference(DateTime.fromMillisecondsSinceEpoch(lastAsked)) <
              minInterval) {
        return false;
      }
      if (!await isAvailable()) {
        return false;
      }
      await storage.write(
          key: lastAskedKey, value: '${now().millisecondsSinceEpoch}');
      await storage.write(key: pointsKey, value: '0');
      await Future<void>.delayed(delay);
      await request();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final reviewPromptProvider = Provider<ReviewPrompt>((ref) {
  final review = InAppReview.instance;
  return ReviewPrompt(
    storage: ref.watch(secureStorageProvider),
    isSupportedPlatform: !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android),
    isAvailable: review.isAvailable,
    request: review.requestReview,
  );
});

/// Link fixo "Avaliar o app" (Perfil): abre a página do app na loja. Não
/// usa a janela, que o sistema pode ignorar sem avisar.
bool canOpenStoreListing() {
  if (kIsWeb) {
    return false;
  }
  return defaultTargetPlatform == TargetPlatform.android ||
      (defaultTargetPlatform == TargetPlatform.iOS && appStoreId.isNotEmpty);
}

Future<void> openStoreListing() => InAppReview.instance
    .openStoreListing(appStoreId: appStoreId.isEmpty ? null : appStoreId);
