import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/navigation_history.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/compact_checkbox.dart';
import '../../../shared/widgets/glass.dart';
import '../../../shared/widgets/pinned_header.dart';
import '../../../shared/widgets/pull_to_refresh.dart';
import '../../events/services/events_repository.dart';
import '../../groups/services/groups_repository.dart';
import '../../reports/pages/reports_page.dart';

/// Extrato (aba da barra): filtros Grupo + Evento e só o card de saldo de
/// quem está logado, com as mesmas funções do card do Saldo (despesas,
/// Pagar). "Todos os eventos" mostra um card por evento. "Extrato geral"
/// abre o extrato completo por período.
class StatementPage extends ConsumerStatefulWidget {
  const StatementPage({super.key});

  @override
  ConsumerState<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends ConsumerState<StatementPage> {
  @override
  void initState() {
    super.initState();
    // Depois do 1º quadro: mudar provider no initState dá erro.
    final previous = navigationHistory.previousOf('/summary');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        applyStatementEntry(ref, previous);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final allEvents = ref.watch(statementAllEventsProvider);
    final loadedEvents = ref.watch(statementEventsProvider).valueOrNull;
    final hasEvents = loadedEvents?.isNotEmpty ?? false;
    final hideClosed = ref.watch(statementHideClosedProvider) ??
        hideClosedByDefault(loadedEvents);
    return RefreshOnOpen(
        providers: [allGroupsProvider],
        child: AppScaffold(
          scrollsBehindTopBar: true,
          title: 'Extrato',
          // Grupo e Evento ficam fixos no topo (painel de vidro); o resto rola
          // por trás.
          child: PinnedHeaderLayout(
            header: const EventFilterFields(allowAllEvents: true),
            builder: (context, top) => PullToRefresh(
              edgeOffset: top,
              onRefresh: () => refreshStatement(ref),
              child: ListView(
                physics: refreshPhysics,
                // "Ocultar fechados" + "Extrato geral" com o mesmo espaço da
                // visão Despesas: a caixa a 32 px dos campos fixos e o link
                // centralizado na linha dela.
                padding: EdgeInsets.fromLTRB(
                    16,
                    top -
                        AppPinnedGap.below +
                        CompactCheckbox.gapBelowHeader -
                        (eventActionButtonHeight - CompactCheckbox.size) / 2,
                    16,
                    16 + bottomBarInset(context)),
                children: [
                  SizedBox(
                    height: eventActionButtonHeight,
                    child: Row(
                      children: [
                        // Sem nenhum evento não há o que ocultar.
                        if (hasEvents)
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: CompactCheckbox(
                                label: 'Ocultar fechados',
                                value: hideClosed,
                                onChanged: (value) => ref
                                    .read(statementHideClosedProvider.notifier)
                                    .state = value,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        TextButton(
                          onPressed: () => context.go('/summary/general'),
                          child: const Text('Extrato geral'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (allEvents)
                    const AllEventsStatementView()
                  else
                    const EventBalanceView(onlyCurrentUser: true),
                ],
              ),
            ),
          ),
        ));
  }
}

/// Filtro ao abrir o Extrato, conforme a tela de onde veio:
/// - de uma tela de grupo (detalhe do grupo, Despesas/Saldos de um evento):
///   mantém o grupo e o evento escolhidos (regra de sempre);
/// - voltando do Extrato geral: não mexe em nada;
/// - de qualquer outra (Início, Grupos, Eventos, Perfil...): "Todos os
///   grupos" e "Todos os eventos".
@visibleForTesting
void applyStatementEntry(WidgetRef ref, String? previous) {
  if (previous != null && previous.startsWith('/summary')) {
    return;
  }
  final fromGroup = previous != null &&
      (previous.startsWith('/groups/') || previous.startsWith('/expenses'));
  if (fromGroup) {
    ref.read(statementAllEventsProvider.notifier).state = false;
    return;
  }
  ref.read(selectedGroupIdProvider.notifier).state = null;
  ref.read(selectedEventIdProvider.notifier).state = null;
  ref.read(statementAllEventsProvider.notifier).state = true;
}
