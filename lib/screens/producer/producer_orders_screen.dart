import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class ProducerOrdersScreen extends ConsumerWidget {
  const ProducerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(producerOrdersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: AsyncBody<List<OrderModel>>(
        value: orders,
        onRetry: () => ref.invalidate(producerOrdersProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No order requests yet', icon: Icons.receipt_long_outlined)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(producerOrdersProvider.future),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return OrderCard(
                      order: o,
                      asProducer: true,
                      actions: [
                        if (o.status == 'requested') ...[
                          FilledButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'accepted'),
                            child: const Text('Accept'),
                          ),
                          OutlinedButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'rejected'),
                            child: const Text('Reject'),
                          ),
                        ],
                        if (o.status == 'accepted')
                          FilledButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'ready'),
                            child: const Text('Mark ready'),
                          ),
                        if (o.status == 'accepted' || o.status == 'ready')
                          OutlinedButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'cancelled'),
                            child: const Text('Cancel'),
                          ),
                      ],
                    );
                  },
                ),
              ),
      ),
    );
  }
}
