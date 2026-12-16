import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class MyOrdersScreen extends ConsumerWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(buyerOrdersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: AsyncBody<List<OrderModel>>(
        value: orders,
        onRetry: () => ref.invalidate(buyerOrdersProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No orders yet', icon: Icons.receipt_long_outlined)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(buyerOrdersProvider.future),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final o = list[i];
                    return OrderCard(
                      order: o,
                      asProducer: false,
                      actions: [
                        if (o.status == 'requested' || o.status == 'accepted' || o.status == 'ready')
                          OutlinedButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'cancelled'),
                            child: const Text('Cancel'),
                          ),
                        if (o.status == 'ready')
                          FilledButton(
                            onPressed: () => changeOrderStatus(context, ref, o.id, 'completed'),
                            child: const Text('Confirm received'),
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
