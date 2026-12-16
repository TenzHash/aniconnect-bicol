import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../shared/widgets.dart';
import 'add_listing_screen.dart';
import 'sales_report_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.goTo});
  final void Function(int index) goTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(myListingsProvider);
    final orders = ref.watch(producerOrdersProvider);
    final profile = ref.watch(profileProvider).valueOrNull;

    final active = listings.valueOrNull?.where((l) => l.status == 'active').length;
    final stock = listings.valueOrNull?.fold<double>(0, (s, l) => s + l.quantity);
    final pending = orders.valueOrNull?.where((o) => o.status == 'requested').length;
    final done = orders.valueOrNull?.where((o) => o.status == 'completed').toList();
    final sales = done?.fold<double>(0, (s, o) => s + o.total);

    Widget tile(String label, String? value, IconData icon, {VoidCallback? onTap}) => Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const Spacer(),
                Text(value ?? '…', style: Theme.of(context).textTheme.headlineSmall),
                Text(label, style: const TextStyle(color: Colors.grey)),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text('Hello, ${profile?.fullName.split(' ').first ?? ''}')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AddListingScreen())),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myListingsProvider);
          ref.invalidate(producerOrdersProvider);
        },
        child: ListView(padding: const EdgeInsets.all(12), children: [
          if (profile != null && !profile.verified)
            const Card(
              color: Color(0xFFFFF8E1),
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Your account is not yet verified'),
                subtitle: Text('Verified producers get a badge and appear in the verified filter.'),
              ),
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
            children: [
              tile('Active listings', active?.toString(), Icons.inventory_2_outlined,
                  onTap: () => goTo(1)),
              tile('Total available stock', stock == null ? null : qty(stock), Icons.scale_outlined,
                  onTap: () => goTo(1)),
              tile('Pending requests', pending?.toString(), Icons.hourglass_top,
                  onTap: () => goTo(2)),
              tile('Completed orders', done?.length.toString(), Icons.check_circle_outline,
                  onTap: () => goTo(2)),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Recorded sales (completed orders)'),
              trailing: Text(sales == null ? '…' : peso.format(sales),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const SalesReportScreen())),
            ),
          ),
          Card(
            margin: const EdgeInsets.only(top: 10),
            child: ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Sales reports'),
              subtitle: const Text('Monthly totals and best sellers'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const SalesReportScreen())),
            ),
          ),
        ]),
      ),
    );
  }
}
