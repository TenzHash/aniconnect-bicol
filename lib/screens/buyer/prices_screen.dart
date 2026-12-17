import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class PricesScreen extends ConsumerWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(priceRecordsProvider);
    final listings = ref.watch(allActiveListingsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Price monitor'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Reference prices'),
            Tab(text: 'Marketplace prices'),
          ]),
        ),
        body: TabBarView(children: [
          // Official / enumerator reference prices, always shown with source and date.
          AsyncBody<List<PriceRecord>>(
            value: records,
            onRetry: () => ref.invalidate(priceRecordsProvider),
            builder: (list) => list.isEmpty
                ? const EmptyState('No reference prices have been published yet',
                    icon: Icons.price_change_outlined)
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final r = list[i];
                      PriceRecord? prev;
                      for (var j = i + 1; j < list.length; j++) {
                        final c = list[j];
                        if (c.commodity.toLowerCase() == r.commodity.toLowerCase() &&
                            c.unit == r.unit &&
                            c.municipalityName == r.municipalityName) {
                          prev = c;
                          break;
                        }
                      }
                      final delta = prev == null ? null : r.price - prev.price;
                      return ListTile(
                        title: Text(r.commodity),
                        subtitle: Text(
                            '${r.municipalityName ?? 'Region-wide'} · Source: ${r.source}\n'
                            'As of ${DateFormat.yMMMd().format(r.recordedAt)}'),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${peso.format(r.price)}/${r.unit}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            if (delta != null && delta != 0)
                              Text(
                                  '${delta > 0 ? '▲' : '▼'} ${peso.format(delta.abs())}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: delta > 0 ? Colors.red : Colors.green)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          // Averages computed from current listings: user-submitted, not official.
          AsyncBody<List<Listing>>(
            value: listings,
            onRetry: () => ref.invalidate(allActiveListingsProvider),
            builder: (list) {
              final groups = <String, List<Listing>>{};
              for (final l in list) {
                groups.putIfAbsent('${l.productName.trim().toLowerCase()}|${l.unit}', () => []).add(l);
              }
              if (groups.isEmpty) {
                return const EmptyState('No active listings yet', icon: Icons.storefront_outlined);
              }
              final entries = groups.values.toList()
                ..sort((a, b) => a.first.productName.compareTo(b.first.productName));
              return ListView(children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                      'Prices set by producers on AniConnect right now. These are not official market prices.',
                      style: TextStyle(color: Colors.grey)),
                ),
                for (final g in entries)
                  Builder(builder: (_) {
                    final prices = g.map((l) => l.price).toList()..sort();
                    final avg = prices.reduce((a, b) => a + b) / prices.length;
                    return ListTile(
                      title: Text(g.first.productName),
                      subtitle: Text(
                          '${g.length} listing(s) · ${peso.format(prices.first)} to ${peso.format(prices.last)} per ${g.first.unit}'),
                      trailing: Text('avg ${peso.format(avg)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  }),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}
