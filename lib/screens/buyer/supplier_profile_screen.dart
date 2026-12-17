import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'listing_detail_screen.dart';

/// Public supplier page: who they are, how reliable they have been, and what they have now.
/// Phone numbers are not shown here; they appear only inside an accepted order.
class SupplierProfileScreen extends ConsumerWidget {
  const SupplierProfileScreen({super.key, required this.producerId});
  final String producerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(supplierProfileProvider(producerId));
    final summary = ref.watch(supplierSummaryProvider(producerId)).valueOrNull;
    final reviews = ref.watch(supplierReviewsProvider(producerId));
    final listings = ref.watch(supplierListingsProvider(producerId));
    final favs = ref.watch(favoriteIdsProvider).valueOrNull ?? <String>{};
    final munis = ref.watch(municipalitiesProvider).valueOrNull;
    final isMe = ref.read(repoProvider).uid == producerId;
    final isFav = favs.contains(producerId);

    Future<void> toggleFav() async {
      try {
        await ref.read(repoProvider).setFavorite(producerId, !isFav);
        ref.invalidate(favoriteIdsProvider);
        ref.invalidate(favoriteProducersProvider);
      } catch (e) {
        if (context.mounted) showSnack(context, friendlyError(e));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Supplier'), actions: [
        if (!isMe)
          IconButton(
            tooltip: isFav ? 'Remove from favorites' : 'Save as favorite',
            icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: Colors.red),
            onPressed: toggleFav,
          ),
      ]),
      body: AsyncBody<Profile?>(
        value: profile,
        onRetry: () => ref.invalidate(supplierProfileProvider(producerId)),
        builder: (p) {
          if (p == null) return const EmptyState('Supplier not found');
          final muni = munis
              ?.where((m) => m.id == p.municipalityId)
              .map((m) => m.label)
              .firstOrNull;
          Widget header(String t) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Text(t, style: Theme.of(context).textTheme.titleMedium),
              );
          return ListView(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const CircleAvatar(radius: 28, child: Icon(Icons.agriculture, size: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                          child: Text(p.displayName,
                              style: Theme.of(context).textTheme.titleLarge)),
                      if (p.verified)
                        const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(Icons.verified, color: Colors.green, size: 20)),
                    ]),
                    Text(p.role[0].toUpperCase() + p.role.substring(1)),
                    if (muni != null) Text(muni),
                  ]),
                ),
              ]),
            ),
            if (summary != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  _stat(context, summary.avgRating == null ? 'New' : summary.avgRating!.toStringAsFixed(1),
                      '${summary.reviewCount} review(s)', Icons.star),
                  _stat(context, '${summary.completedOrders}', 'completed orders', Icons.check_circle_outline),
                  _stat(context, '${summary.activeListings}', 'listings now', Icons.inventory_2_outlined),
                ]),
              ),
            header('Available now'),
            AsyncBody<List<Listing>>(
              value: listings,
              builder: (list) => list.isEmpty
                  ? const Padding(padding: EdgeInsets.all(16), child: Text('No active listings'))
                  : Column(children: [
                      for (final l in list)
                        ListTile(
                          leading: ListingImage(l.imageUrl, size: 48),
                          title: Text(l.productName),
                          subtitle: Text('${qty(l.quantity)} ${l.unit} available'),
                          trailing: Text('${peso.format(l.price)}/${l.unit}'),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
                        ),
                    ]),
            ),
            header('Reviews'),
            AsyncBody<List<ReviewItem>>(
              value: reviews,
              builder: (list) => list.isEmpty
                  ? const Padding(padding: EdgeInsets.all(16), child: Text('No reviews yet'))
                  : Column(children: [
                      for (final r in list)
                        ListTile(
                          title: Row(children: [
                            for (var i = 1; i <= 5; i++)
                              Icon(i <= r.rating ? Icons.star : Icons.star_border,
                                  size: 16, color: Colors.amber),
                          ]),
                          subtitle: Text(
                              '${r.comment == null || r.comment!.isEmpty ? '' : '${r.comment}\n'}'
                              '${r.reviewerName ?? 'Buyer'} · ${DateFormat.yMMMd().format(r.createdAt)}'),
                        ),
                    ]),
            ),
            const SizedBox(height: 24),
          ]);
        },
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label, IconData icon) => Expanded(
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ),
      );
}
