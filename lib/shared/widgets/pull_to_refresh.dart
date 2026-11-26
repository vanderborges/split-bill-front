import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Atualiza [providers] toda vez que a tela abre (Início, Grupos, Eventos,
/// Extrato): o que já estava guardado aparece na hora e é trocado pelo que
/// vier do servidor, sem piscar (`when` mostra o valor anterior enquanto
/// recarrega). O que ainda está no 1º carregamento (nunca teve valor) não é
/// recarregado de novo, senão seria uma chamada dobrada.
///
/// As rotas usam `go`, então cada visita à tela monta este widget de novo.
class RefreshOnOpen extends ConsumerStatefulWidget {
  const RefreshOnOpen({
    super.key,
    required this.providers,
    required this.child,
  });

  final List<ProviderBase<Object?>> providers;
  final Widget child;

  @override
  ConsumerState<RefreshOnOpen> createState() => _RefreshOnOpenState();
}

class _RefreshOnOpenState extends ConsumerState<RefreshOnOpen> {
  @override
  void initState() {
    super.initState();
    // Depois do 1º quadro: invalidar no meio do build da árvore não é
    // permitido. A própria tela já leu os providers nesse build, por isso a
    // regra olha se já havia valor (e não se o provider existia).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      for (final provider in widget.providers) {
        final state = ref.read(provider);
        final firstLoad =
            state is AsyncValue && !state.hasValue && !state.hasError;
        if (!firstLoad) {
          ref.invalidate(provider);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
