import 'package:flutter/material.dart';

import '../shared/notifications_screen.dart';
import '../shared/profile_screen.dart';
import 'marketplace_screen.dart';
import 'my_orders_screen.dart';

class BuyerShell extends StatefulWidget {
  const BuyerShell({super.key});
  @override
  State<BuyerShell> createState() => _BuyerShellState();
}

class _BuyerShellState extends State<BuyerShell> {
  int _i = 0;
  static const _pages = [
    MarketplaceScreen(),
    MyOrdersScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _i, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Marketplace'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'My Orders'),
            NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      );
}
