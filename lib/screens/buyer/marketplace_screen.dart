import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'listing_detail_screen.dart';
import 'prices_screen.dart';

class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});
  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen> {
  final _search = TextEditingController();

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FilterSheet(),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(listingFilterProvider);
    final listings = ref.watch(listingsProvider);
    final cats = ref.watch(categoriesProvider);
    final active = (filter.municipalityId != null ? 1 : 0) +
        (filter.maxPrice != null ? 1 : 0) +
        (filter.verifiedOnly ? 1 : 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AniConnect Bicol'),
        actions: [
          IconButton(
            icon: const Icon(Icons.trending_up),
            tooltip: 'Price monitor',
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const PricesScreen())),
          ),
          Badge(
            isLabelVisible: active > 0,
            label: Text('$active'),
            child: IconButton(
                icon: const Icon(Icons.tune), tooltip: 'Filters', onPressed: _openFilters),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SearchBar(
              controller: _search,
              hintText: 'Search vegetables, fruits, seafood...',
              leading: const Icon(Icons.search),
              onSubmitted: (v) => ref.read(listingFilterProvider.notifier).state =
                  filter.copyWith(query: v),
              trailing: [
                if (_search.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _search.clear();
                      ref.read(listingFilterProvider.notifier).state =
                          filter.copyWith(query: '');
                    },
                  ),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
      ),
      body: Column(children: [
        if (ref.watch(offlineProvider))
          Container(
            width: double.infinity,
            color: Colors.amber.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: const Text('Offline: showing the listings saved on this phone.',
                style: TextStyle(fontSize: 12)),
          ),
        SizedBox(
          height: 52,
          child: cats.maybeWhen(
            data: (list) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: filter.categoryId == null,
                    onSelected: (_) => ref.read(listingFilterProvider.notifier).state =
                        filter.copyWith(categoryId: null),
                  ),
                ),
                for (final c in list)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c.name),
                      selected: filter.categoryId == c.id,
                      onSelected: (_) => ref.read(listingFilterProvider.notifier).state =
                          filter.copyWith(categoryId: c.id),
                    ),
                  ),
              ],
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ),
        Expanded(
          child: AsyncBody<List<Listing>>(
            value: listings,
            onRetry: () => ref.invalidate(listingsProvider),
            builder: (list) => list.isEmpty
                ? const EmptyState('No listings match your search', icon: Icons.search_off)
                : RefreshIndicator(
                    onRefresh: () async => ref.refresh(listingsProvider.future),
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) => _ListingTile(list[i]),
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

class _ListingTile extends StatelessWidget {
  const _ListingTile(this.l);
  final Listing l;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(10),
          leading: ListingImage(l.imageUrl, size: 64),
          title: Text(l.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${peso.format(l.price)}/${l.unit}  •  ${qty(l.quantity)} ${l.unit} available'),
            Row(children: [
              Flexible(
                  child: Text('${l.producerName ?? ''} · ${l.municipalityName ?? ''}',
                      overflow: TextOverflow.ellipsis)),
              if (l.producerVerified)
                const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.verified, size: 14, color: Colors.green)),
            ]),
          ]),
          isThreeLine: true,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
        ),
      );
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late ListingFilter f = ref.read(listingFilterProvider);
  late final _price = TextEditingController(text: f.maxPrice?.toString() ?? '');

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final munis = ref.watch(municipalitiesProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Filters', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        munis.maybeWhen(
          data: (list) => DropdownButtonFormField<int?>(
            value: f.municipalityId,
            decoration: const InputDecoration(labelText: 'Municipality'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('All municipalities')),
              ...list.map((m) => DropdownMenuItem<int?>(value: m.id, child: Text(m.label))),
            ],
            onChanged: (v) => setState(() => f = f.copyWith(municipalityId: v)),
          ),
          orElse: () => const LinearProgressIndicator(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Max price per unit (₱)'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Verified suppliers only'),
          value: f.verifiedOnly,
          onChanged: (v) => setState(() => f = f.copyWith(verifiedOnly: v)),
        ),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                ref.read(listingFilterProvider.notifier).state =
                    ListingFilter(query: f.query, categoryId: f.categoryId);
                Navigator.pop(context);
              },
              child: const Text('Reset'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () {
                final p = double.tryParse(_price.text.trim());
                ref.read(listingFilterProvider.notifier).state =
                    f.copyWith(maxPrice: p);
                Navigator.pop(context);
              },
              child: const Text('Apply'),
            ),
          ),
        ]),
      ]),
    );
  }
}
