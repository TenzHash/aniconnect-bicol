import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'add_listing_screen.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(myListingsProvider);

    Future<void> run(Future<void> Function() fn) async {
      try {
        await fn();
        ref.invalidate(myListingsProvider);
        ref.invalidate(listingsProvider);
      } catch (e) {
        if (context.mounted) showSnack(context, friendlyError(e));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Products')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add product',
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AddListingScreen())),
        child: const Icon(Icons.add),
      ),
      body: AsyncBody<List<Listing>>(
        value: listings,
        onRetry: () => ref.invalidate(myListingsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No products yet. Tap + to add one.',
                icon: Icons.inventory_2_outlined)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(myListingsProvider.future),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final l = list[i];
                    final low = l.quantity > 0 && l.quantity <= l.minOrder * 2;
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        leading: ListingImage(l.imageUrl),
                        title: Text(l.productName),
                        subtitle: Text(
                            '${peso.format(l.price)}/${l.unit}\n'
                            'Stock: ${qty(l.quantity)} ${l.unit}'
                            '${l.quantity == 0 ? ' (sold out)' : low ? ' (low)' : ''}'
                            '${l.status == 'hidden' ? '  •  Hidden' : ''}'),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) async {
                            switch (v) {
                              case 'stock':
                                final n = await _askStock(context, l);
                                if (n != null) {
                                  run(() => ref
                                      .read(repoProvider)
                                      .updateListing(l.id, {'quantity': n}));
                                }
                              case 'edit':
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => AddListingScreen(existing: l)));
                              case 'toggle':
                                run(() => ref.read(repoProvider).updateListing(l.id,
                                    {'status': l.status == 'active' ? 'hidden' : 'active'}));
                              case 'delete':
                                run(() => ref.read(repoProvider).removeListing(l.id));
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('Edit details')),
                            const PopupMenuItem(value: 'stock', child: Text('Adjust stock')),
                            PopupMenuItem(
                                value: 'toggle',
                                child: Text(l.status == 'active' ? 'Hide listing' : 'Show listing')),
                            const PopupMenuItem(value: 'delete', child: Text('Remove')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<double?> _askStock(BuildContext context, Listing l) {
    final c = TextEditingController(text: qty(l.quantity));
    return showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Available ${l.unit} of ${l.productName}'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(c.text.trim());
              if (v == null || v < 0) return;
              Navigator.pop(context, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
