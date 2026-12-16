import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../shared/notifications_screen.dart';
import '../shared/profile_screen.dart';
import 'marketplace_screen.dart';
import 'my_orders_screen.dart';
import 'suppliers_screen.dart';

class BuyerShell extends ConsumerWidget {
  const BuyerShell({super.key});

  static const _pages = [
    MarketplaceScreen(),
    SuppliersScreen(),
    MyOrdersScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(buyerTabProvider);
    return Scaffold(
      body: IndexedStack(index: i, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => ref.read(buyerTabProvider.notifier).state = v,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Market'),
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Suppliers'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
