import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'favorites_screen.dart';

/// Municipality-based supply view: where producers are listing products right now.
/// Counts come from marketplace listings only, not official production statistics.
class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});

  void _open(BuildContext context, WidgetRef ref, MunicipalitySupply m) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${m.name}, ${m.province}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('${m.listingCount} active listing(s) from ${m.producerCount} producer(s)'),
          const SizedBox(height: 4),
          const Text('Marketplace-reported supply only; not official production data.',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: m.listingCount == 0
                  ? null
                  : () {
                      ref.read(listingFilterProvider.notifier).state =
                          ListingFilter(municipalityId: m.id);
                      ref.read(buyerTabProvider.notifier).state = 0;
                      Navigator.pop(context);
                    },
              child: const Text('View listings'),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(municipalitySupplyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Suppliers by municipality'), actions: [
        IconButton(
          tooltip: 'Favorite suppliers',
          icon: const Icon(Icons.favorite_border),
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const FavoritesScreen())),
        ),
      ]),
      body: AsyncBody<List<MunicipalitySupply>>(
        value: data,
        onRetry: () => ref.invalidate(municipalitySupplyProvider),
        builder: (list) {
          final mapped = list.where((m) => m.lat != null && m.lng != null).toList();
          return Column(children: [
            SizedBox(
              height: 280,
              child: FlutterMap(
                options: const MapOptions(
                  initialCenter: LatLng(13.2, 123.65),
                  initialZoom: 9,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.aniconnect.aniconnect_bicol',
                  ),
                  MarkerLayer(markers: [
                    for (final m in mapped)
                      Marker(
                        point: LatLng(m.lat!, m.lng!),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _open(context, ref, m),
                          child: CircleAvatar(
                            backgroundColor:
                                m.listingCount > 0 ? Colors.green.shade700 : Colors.grey,
                            child: Text('${m.listingCount}',
                                style: const TextStyle(color: Colors.white, fontSize: 13)),
                          ),
                        ),
                      ),
                  ]),
                  const RichAttributionWidget(attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ]),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => ref.refresh(municipalitySupplyProvider.future),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final m = list[i];
                    return ListTile(
                      leading: Icon(Icons.place,
                          color: m.listingCount > 0 ? Colors.green : Colors.grey),
                      title: Text('${m.name}, ${m.province}'),
                      subtitle: Text('${m.listingCount} listing(s) · ${m.producerCount} producer(s)'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(context, ref, m),
                    );
                  },
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
