import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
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
                        if (o.status == 'completed' && !o.reviewed)
                          FilledButton(
                            onPressed: () => _review(context, ref, o),
                            child: const Text('Rate supplier'),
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

Future<void> _review(BuildContext context, WidgetRef ref, OrderModel o) async {
  int rating = 5;
  final comment = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text('Rate ${o.producerName ?? 'supplier'}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                icon: Icon(i <= rating ? Icons.star : Icons.star_border, color: Colors.amber),
                onPressed: () => setS(() => rating = i),
              ),
          ]),
          TextField(
            controller: comment,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Comment (optional)'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
        ],
      ),
    ),
  );
  if (ok != true) return;
  try {
    await ref.read(repoProvider).submitReview(
          orderId: o.id,
          producerId: o.producerId,
          rating: rating,
          comment: comment.text.trim().isEmpty ? null : comment.text.trim(),
        );
    ref.invalidate(buyerOrdersProvider);
    if (context.mounted) showSnack(context, 'Thanks for your review');
  } catch (e) {
    if (context.mounted) showSnack(context, friendlyError(e));
  }
}
