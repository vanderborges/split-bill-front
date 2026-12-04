import 'package:dio/dio.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/exclusive_open.dart';
import '../../../core/routes/navigation_history.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/api_error.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/glass.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/loading_state.dart';
import '../../events/services/events_repository.dart';
import '../../groups/services/groups_repository.dart';
import '../models/notification_model.dart';
import '../services/notifications_repository.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final hasNotifications =
        notificationsAsync.valueOrNull?.isNotEmpty ?? false;

    return AppScaffold(
      scrollsBehindTopBar: true,
      title: 'Notificações',
      // Sem a barra de menus; a seta volta pra tela de onde veio.
      showBottomBar: false,
      // Só aqui o apelido sai da barra (as ações ocupam o espaço).
      showUserName: false,
      onBack: () =>
          goBack(context, fallback: ref.read(notificationsReturnPathProvider)),
      actions: [
        if (notificationsAsync.valueOrNull?.any((item) => !item.isRead) ??
            false)
          IconButton(
            tooltip: 'Marcar todas como lidas',
            icon: const Icon(Icons.done_all),
            onPressed: () => _markAllAsRead(
                ref,
                notificationsAsync.valueOrNull!
                    .where((item) => !item.isRead)
                    .toList()),
          ),
        if (hasNotifications)
          IconButton(
            tooltip: 'Limpar todas',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () =>
                openExclusive(() => _confirmClearAll(context, ref)),
          ),
      ],
      child: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none,
              title: 'Nenhuma notificação por aqui.',
              message: 'Avisos sobre pagamentos pendentes aparecem aqui.',
            );
          }
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg + topBarInset(context),
                AppSpacing.lg,
                AppSpacing.lg + bottomBarInset(context)),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              // Arrastar pra esquerda mostra "Marcar como lida" e "Excluir".
              final scheme = Theme.of(context).colorScheme;
              return Slidable(
                key: ValueKey(notification.id),
                groupTag: 'notifications',
                endActionPane: ActionPane(
                  motion: const DrawerMotion(),
                  extentRatio: notification.isRead ? 0.3 : 0.6,
                  children: [
                    if (!notification.isRead)
                      SlidableAction(
                        onPressed: (_) => _markAsRead(ref, notification),
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                        icon: Icons.mark_email_read_outlined,
                        label: 'Marcar como lida',
                      ),
                    SlidableAction(
                      onPressed: (_) async {
                        if (await _confirmDelete(context)) {
                          await _delete(ref, notification);
                        }
                      },
                      backgroundColor: scheme.errorContainer,
                      foregroundColor: scheme.onErrorContainer,
                      icon: Icons.delete_outline,
                      label: 'Excluir',
                    ),
                  ],
                ),
                // Sem a figurinha "Bom dia" na cobrança (removida em
                // 31/10/2026): só o texto.
                child: _notificationTile(context, ref, notification),
              );
            },
          );
        },
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: friendlyApiError(error,
              fallback: 'Não foi possível carregar as notificações.'),
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
      ),
    );
  }

  Widget _notificationTile(
      BuildContext context, WidgetRef ref, NotificationModel notification) {
    return ListTile(
      // Tocar no sino só marca como lida (sem abrir a tela do aviso).
      leading: IconButton(
        tooltip: notification.isRead ? 'Lida' : 'Marcar como lida',
        onPressed:
            notification.isRead ? null : () => _markAsRead(ref, notification),
        icon: Icon(
          notification.isRead
              ? Icons.notifications_none
              : Icons.notifications_active,
          color: notification.isRead
              ? Theme.of(context).disabledColor
              : Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        notification.message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            fontWeight: notification.isRead ? null : FontWeight.w600),
      ),
      subtitle: Text(_formatDateTime(notification.createdAt),
          style: Theme.of(context).textTheme.bodySmall),
      trailing: notification.pixKey == null
          ? null
          : Tooltip(
              message: 'Copiar PIX de ${notification.receiverName}',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _copyPixKey(context, notification),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.copy_outlined, size: 20),
                      const SizedBox(height: 2),
                      Text('Copiar PIX',
                          style: Theme.of(context).textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
            ),
      onTap: () => openExclusive(() => _open(context, ref, notification)),
    );
  }
}

/// Toque na notificação: marca como lida e abre a tela que faz sentido —
/// cobrança e pagamento informado/confirmado abrem o saldo do evento em
/// Despesas; "entrou no grupo" abre Grupos. Sem destino (backend antigo
/// sem grupo do evento), só marca como lida. Evento excluído ou que a pessoa
/// não vê mais: avisa e fica na lista (antes abria outro evento do grupo).
Future<void> _open(
    BuildContext context, WidgetRef ref, NotificationModel notification) async {
  if (!notification.isRead) {
    _markAsRead(ref, notification);
  }
  if (notification.type == 'MEMBER_JOINED') {
    await _openJoinedGroup(context, ref, notification.groupId);
    return;
  }
  final eventId = notification.eventId;
  final groupId = notification.groupId;
  if (eventId == null || groupId == null) {
    return;
  }
  final bool available;
  try {
    available = await isEventAvailable(
        ref.read(eventsRepositoryProvider), groupId, eventId);
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyApiError(error,
              fallback: 'Não foi possível abrir o evento.'))));
    }
    return;
  }
  if (!context.mounted) {
    return;
  }
  if (!available) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este evento não está mais disponível.')));
    return;
  }
  selectEvent(ref, groupId: groupId, eventId: eventId);
  ref.invalidate(selectedEventProvider);
  // Despesa nova ("Avisar participantes") abre a lista de despesas.
  context.go(notification.type == 'EXPENSE_CREATED'
      ? '/expenses'
      : '/expenses?view=saldo');
}

/// "Entrou no grupo": abre Eventos já filtrado no grupo; grupo sem nenhum
/// evento abre os participantes dele. Backend antigo (sem grupo): lista de
/// Grupos. Grupo excluído ou de onde saiu: avisa e fica na lista.
Future<void> _openJoinedGroup(
    BuildContext context, WidgetRef ref, String? groupId) async {
  if (groupId == null) {
    context.go('/groups');
    return;
  }
  final GroupDestination destination;
  try {
    destination = await joinedGroupDestination(
        ref.read(eventsRepositoryProvider), groupId);
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(friendlyApiError(error,
              fallback: 'Não foi possível abrir o grupo.'))));
    }
    return;
  }
  if (!context.mounted) {
    return;
  }
  switch (destination) {
    case GroupDestination.unavailable:
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Este grupo não está mais disponível.')));
    case GroupDestination.members:
      context.go('/groups/$groupId');
    case GroupDestination.events:
      // Mesmo caminho do "Ver eventos" do grupo.
      ref.read(selectedGroupIdProvider.notifier).state = groupId;
      ref.read(selectedEventIdProvider.notifier).state = null;
      ref.invalidate(eventsProvider);
      ref.invalidate(selectedEventProvider);
      context.go('/events');
  }
}

enum GroupDestination { events, members, unavailable }

@visibleForTesting
Future<GroupDestination> joinedGroupDestination(
    EventsRepository events, String groupId) async {
  try {
    final list = await events.list(groupId: groupId);
    return list.isEmpty ? GroupDestination.members : GroupDestination.events;
  } on DioException catch (error) {
    final status = error.response?.statusCode;
    if (status != null && status >= 400 && status < 500) {
      return GroupDestination.unavailable;
    }
    rethrow;
  }
}

/// O evento ainda aparece pra pessoa (não foi excluído, o grupo existe e ela
/// continua nele). Grupo de onde saiu ou excluído: o servidor recusa (4xx),
/// e isso também conta como indisponível. Sem conexão: lança o erro.
@visibleForTesting
Future<bool> isEventAvailable(
    EventsRepository events, String groupId, String eventId) async {
  try {
    final list = await events.list(groupId: groupId);
    return list.any((event) => event.id == eventId);
  } on DioException catch (error) {
    final status = error.response?.statusCode;
    if (status != null && status >= 400 && status < 500) {
      return false;
    }
    rethrow;
  }
}

Future<void> _markAsRead(WidgetRef ref, NotificationModel notification) async {
  try {
    await ref.read(notificationsRepositoryProvider).markAsRead(notification.id);
    ref.invalidate(notificationsProvider);
  } catch (_) {
    // Falha ao marcar como lida não é crítica — a notificação continua
    // visível e a pessoa pode tentar de novo.
  }
}

/// Uma chamada por notificação não lida (o backend não tem "todas"): são
/// poucas e assim funciona com qualquer versão do servidor.
Future<void> _markAllAsRead(
    WidgetRef ref, List<NotificationModel> unread) async {
  final repository = ref.read(notificationsRepositoryProvider);
  try {
    await Future.wait(unread.map((item) => repository.markAsRead(item.id)));
  } catch (_) {
    // As que falharem continuam não lidas.
  } finally {
    ref.invalidate(notificationsProvider);
  }
}

Future<bool> _confirmDelete(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remover notificação'),
      content: const Text('Deseja remover esta notificação?'),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar')),
        FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover')),
      ],
    ),
  );
  return confirmed ?? false;
}

Future<void> _delete(WidgetRef ref, NotificationModel notification) async {
  try {
    await ref.read(notificationsRepositoryProvider).delete(notification.id);
  } finally {
    // Mesmo se a chamada falhar, invalida pra refletir o estado real do
    // servidor (o Dismissible já tirou o item da tela otimisticamente).
    ref.invalidate(notificationsProvider);
  }
}

Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Limpar notificações'),
      content: const Text(
          'Remove todas as notificações desta conta. Essa ação não pode ser desfeita.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar')),
        FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Limpar tudo')),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  try {
    await ref.read(notificationsRepositoryProvider).clearAll();
    ref.invalidate(notificationsProvider);
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(friendlyApiError(error,
                fallback: 'Não foi possível limpar as notificações.'))),
      );
    }
  }
}

Future<void> _copyPixKey(
    BuildContext context, NotificationModel notification) async {
  final pixKey = notification.pixKey;
  if (pixKey == null) {
    return;
  }
  await Clipboard.setData(ClipboardData(text: pixKey));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Chave PIX de ${notification.receiverName ?? "destinatário"} copiada.')),
    );
  }
}

String _formatDateTime(DateTime value) {
  final date =
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  final time =
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  return '$date às $time';
}
