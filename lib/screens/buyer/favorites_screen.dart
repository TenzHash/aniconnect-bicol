import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'supplier_profile_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoriteProducersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Favorite suppliers')),
      body: AsyncBody<List<Profile>>(
        value: favs,
        onRetry: () => ref.invalidate(favoriteProducersProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No favorites yet. Tap the heart on a supplier page.',
                icon: Icons.favorite_border)
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final p = list[i];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.agriculture)),
                    title: Row(children: [
                      Flexible(child: Text(p.displayName)),
                      if (p.verified)
                        const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.verified, size: 16, color: Colors.green)),
                    ]),
                    subtitle: Text(p.role),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => SupplierProfileScreen(producerId: p.id)));
                      ref.invalidate(favoriteProducersProvider);
                    },
                  );
                },
              ),
      ),
    );
  }
}
