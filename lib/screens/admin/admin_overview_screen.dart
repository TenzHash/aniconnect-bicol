import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Platform overview')),
      body: AsyncBody<AdminStats>(
        value: stats,
        onRetry: () => ref.invalidate(adminStatsProvider),
        builder: (s) {
          final rate = s.completionRate;
          Widget card(String label, String value, IconData icon) => Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: Theme.of(context).colorScheme.primary),
                    const Spacer(),
                    Text(value, style: Theme.of(context).textTheme.headlineSmall),
                    Text(label, style: const TextStyle(color: Colors.grey)),
                  ]),
                ),
              );
          List<Widget> ranked(String title, Map<String, int> m) {
            final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            return [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
                child: Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (e.isEmpty) const Padding(padding: EdgeInsets.all(4), child: Text('No data yet')),
              for (final x in e.take(8))
                ListTile(dense: true, title: Text(x.key), trailing: Text('${x.value}')),
            ];
          }

          return RefreshIndicator(
            onRefresh: () async => ref.refresh(adminStatsProvider.future),
            child: ListView(padding: const EdgeInsets.all(12), children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  card('Farmers, fishermen, co-ops', '${s.producers}', Icons.agriculture),
                  card('Buyers', '${s.buyers}', Icons.shopping_basket_outlined),
                  card('Active listings', '${s.activeListings}', Icons.inventory_2_outlined),
                  card('Total orders', '${s.totalOrders}', Icons.receipt_long_outlined),
                  card('Completed orders', '${s.completedOrders}', Icons.check_circle_outline),
                  card('Completion rate',
                      rate == null ? 'n/a' : '${(rate * 100).toStringAsFixed(0)}%',
                      Icons.percent),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                    'Completion rate = completed / (completed + cancelled). '
                    'All figures are platform activity, not official agricultural statistics.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ),
              ...ranked('Orders by municipality (listing location)', s.ordersByMunicipality),
              ...ranked('Most listed commodities', s.listingsByCommodity),
            ]),
          );
        },
      ),
    );
  }
}
