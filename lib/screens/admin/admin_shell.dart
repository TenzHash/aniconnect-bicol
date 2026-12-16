import 'package:flutter/material.dart';

import '../shared/profile_screen.dart';
import 'admin_accounts_screen.dart';
import 'admin_listings_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_prices_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;
  static const _pages = [
    AdminOverviewScreen(),
    AdminAccountsScreen(),
    AdminListingsScreen(),
    AdminPricesScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _i, children: _pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (v) => setState(() => _i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Overview'),
            NavigationDestination(icon: Icon(Icons.verified_user_outlined), label: 'Accounts'),
            NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Listings'),
            NavigationDestination(icon: Icon(Icons.price_change_outlined), label: 'Prices'),
            NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      );
}
