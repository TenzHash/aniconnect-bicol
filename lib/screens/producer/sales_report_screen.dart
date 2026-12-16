import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

/// Producer sales report built from completed orders (recorded sales, not payments).
class SalesReportScreen extends ConsumerWidget {
  const SalesReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(producerOrdersProvider);
    final rating = ref.watch(producerRatingProvider(ref.read(repoProvider).uid)).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Sales reports')),
      body: AsyncBody<List<OrderModel>>(
        value: orders,
        onRetry: () => ref.invalidate(producerOrdersProvider),
        builder: (all) {
          final done = all.where((o) => o.status == 'completed').toList();
          if (done.isEmpty) {
            return const EmptyState('No completed orders yet', icon: Icons.bar_chart);
          }
          final total = done.fold<double>(0, (s, o) => s + o.total);

          // Month key uses the date the order reached "completed" (last update).
          final byMonth = <String, double>{};
          for (final o in done) {
            final k = DateFormat('yyyy-MM').format(o.updatedAt);
            byMonth[k] = (byMonth[k] ?? 0) + o.total;
          }
          final months = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));

          final byProduct = <String, ({double qty, double sales, String unit})>{};
          for (final o in done) {
            final p = byProduct[o.productName];
            byProduct[o.productName] = (
              qty: (p?.qty ?? 0) + o.quantity,
              sales: (p?.sales ?? 0) + o.total,
              unit: o.unit,
            );
          }
          final products = byProduct.entries.toList()
            ..sort((a, b) => b.value.sales.compareTo(a.value.sales));

          final cancelled = all.where((o) => o.status == 'cancelled' || o.status == 'rejected').length;

          Widget header(String t) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Text(t, style: Theme.of(context).textTheme.titleMedium),
              );

          return ListView(children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Total recorded sales'),
                subtitle: Text('${done.length} completed order(s) · $cancelled cancelled/rejected'),
                trailing: Text(peso.format(total),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            if (rating != null && rating.count > 0)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: Text('${rating.average.toStringAsFixed(1)} average rating'),
                  subtitle: Text('${rating.count} review(s)'),
                ),
              ),
            header('Monthly transactions'),
            for (final k in months)
              ListTile(
                dense: true,
                title: Text(DateFormat.yMMMM().format(DateTime.parse('$k-01'))),
                trailing: Text(peso.format(byMonth[k]!)),
              ),
            header('Best-selling products'),
            for (final e in products.take(10))
              ListTile(
                dense: true,
                title: Text(e.key),
                subtitle: Text('${qty(e.value.qty)} ${e.value.unit} sold'),
                trailing: Text(peso.format(e.value.sales)),
              ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Sales are recorded when the buyer confirms receipt. Payments are arranged outside the app.',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          ]);
        },
      ),
    );
  }
}
