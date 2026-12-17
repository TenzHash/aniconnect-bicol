import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'admin_reports_screen.dart';

class AdminListingsScreen extends ConsumerWidget {
  const AdminListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(adminListingsProvider);

    Future<void> run(Future<void> Function() fn) async {
      try {
        await fn();
        ref.invalidate(adminListingsProvider);
        ref.invalidate(listingsProvider);
      } catch (e) {
        if (context.mounted) showSnack(context, friendlyError(e));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Moderate listings'), actions: [
        TextButton.icon(
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Reports'),
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const AdminReportsScreen())),
        ),
      ]),
      body: AsyncBody<List<Listing>>(
        value: listings,
        onRetry: () => ref.invalidate(adminListingsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No listings', icon: Icons.fact_check_outlined)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(adminListingsProvider.future),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final l = list[i];
                    return Card(
                      child: ListTile(
                        leading: ListingImage(l.imageUrl),
                        title: Text(l.productName),
                        subtitle: Text(
                            '${l.producerName ?? ''} · ${l.municipalityName ?? ''}\n'
                            '${peso.format(l.price)}/${l.unit} · ${qty(l.quantity)} ${l.unit}'
                            '${l.status == 'hidden' ? ' · HIDDEN' : ''}'),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            final repo = ref.read(repoProvider);
                            if (v == 'toggle') {
                              run(() => repo.updateListing(
                                  l.id, {'status': l.status == 'active' ? 'hidden' : 'active'}));
                            } else if (v == 'remove') {
                              run(() => repo.removeListing(l.id));
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'toggle',
                                child: Text(l.status == 'active' ? 'Hide listing' : 'Restore listing')),
                            const PopupMenuItem(value: 'remove', child: Text('Remove')),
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
}
