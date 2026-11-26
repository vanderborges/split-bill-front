import 'package:flutter/material.dart';

/// Rolagem que sempre aceita o "puxar para baixo", mesmo com a lista curta
/// ou vazia (no Android, sem isso, lista que cabe na tela não rola). Usar
/// como `physics` da lista dentro de [PullToRefresh].
const refreshPhysics = AlwaysScrollableScrollPhysics();

/// "Puxar para baixo para atualizar" das telas principais (Início, Grupos,
/// Eventos, Extrato). [edgeOffset] = onde a lista começa de verdade (abaixo
/// da barra superior e dos campos fixos do [PinnedHeaderLayout]), para o
/// indicador não nascer escondido atrás deles. A lista de [child] precisa
/// usar [refreshPhysics].
///
/// Erro ao atualizar não sai daqui: a tela já mostra o erro do provider
/// (com "Tentar novamente").
class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double edgeOffset;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator.adaptive(
      edgeOffset: edgeOffset,
      onRefresh: () async {
        try {
          await onRefresh();
        } catch (_) {
          // A tela mostra o erro do provider.
        }
      },
      child: child,
    );
  }
}
