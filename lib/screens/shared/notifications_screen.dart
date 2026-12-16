import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/models.dart';
import '../../providers.dart';
import 'widgets.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), actions: [
        TextButton(
          onPressed: () async {
            await ref.read(repoProvider).markAllRead();
            ref.invalidate(notificationsProvider);
          },
          child: const Text('Mark all read'),
        ),
      ]),
      body: AsyncBody<List<AppNotification>>(
        value: items,
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No notifications yet', icon: Icons.notifications_none)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(notificationsProvider.future),
                child: ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final n = list[i];
                    return ListTile(
                      leading: Icon(n.isRead ? Icons.notifications_none : Icons.notifications_active,
                          color: n.isRead ? Colors.grey : Colors.orange),
                      title: Text(n.title,
                          style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                      subtitle: Text(n.message),
                      trailing: Text(DateFormat.MMMd().add_jm().format(n.createdAt),
                          style: const TextStyle(fontSize: 11)),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
