import 'package:flutter/material.dart';

import '../shared/notifications_screen.dart';
import '../shared/profile_screen.dart';
import 'dashboard_screen.dart';
import 'my_listings_screen.dart';
import 'producer_orders_screen.dart';

class ProducerShell extends StatefulWidget {
  const ProducerShell({super.key});
  @override
  State<ProducerShell> createState() => _ProducerShellState();
}

class _ProducerShellState extends State<ProducerShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(goTo: (i) => setState(() => _i = i)),
      const MyListingsScreen(),
      const ProducerOrdersScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'My Products'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
