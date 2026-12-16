import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import 'chat_screen.dart';

final peso = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
String qty(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.builder, this.onRetry});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(friendlyError(e), textAlign: TextAlign.center),
              if (onRetry != null)
                TextButton(onPressed: onRetry, child: const Text('Retry')),
            ]),
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: Colors.grey),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(color: Colors.grey)),
        ]),
      );
}

Color statusColor(String s) => switch (s) {
      'requested' => Colors.orange,
      'accepted' => Colors.blue,
      'ready' => Colors.teal,
      'completed' => Colors.green,
      _ => Colors.red,
    };

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => Chip(
        label: Text(status[0].toUpperCase() + status.substring(1),
            style: const TextStyle(color: Colors.white, fontSize: 12)),
        backgroundColor: statusColor(status),
        visualDensity: VisualDensity.compact,
        side: BorderSide.none,
      );
}

class ListingImage extends StatelessWidget {
  const ListingImage(this.url, {super.key, this.size = 64});
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: url == null
            ? Container(
                width: size,
                height: size,
                color: Colors.green.shade50,
                child: const Icon(Icons.eco, color: kGreen))
            : Image.network(url!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    width: size,
                    height: size,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image))),
      );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.asProducer, required this.actions});
  final OrderModel order;
  final bool asProducer;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final other = asProducer ? order.buyerName : order.producerName;
    final phone = asProducer ? order.buyerPhone : order.producerPhone;
    final showPhone = order.status == 'accepted' || order.status == 'ready' || order.status == 'completed';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(order.productName,
                    style: Theme.of(context).textTheme.titleMedium)),
            StatusChip(order.status),
          ]),
          const SizedBox(height: 4),
          Text('${qty(order.quantity)} ${order.unit} × ${peso.format(order.unitPrice)}'
              ' = ${peso.format(order.total)}'),
          Text('${asProducer ? 'Buyer' : 'Supplier'}: ${other ?? '-'}'),
          if (showPhone && phone != null) Text('Contact: $phone'),
          if (order.note != null && order.note!.isNotEmpty) Text('Note: ${order.note}'),
          Text(DateFormat.yMMMd().add_jm().format(order.createdAt),
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Chat'),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChatScreen(orderId: order.id, title: order.productName))),
            ),
            ...actions,
          ]),
        ]),
      ),
    );
  }
}

/// Runs an order status change with error handling and refresh.
Future<void> changeOrderStatus(
    BuildContext context, WidgetRef ref, String id, String status) async {
  try {
    await ref.read(repoProvider).setOrderStatus(id, status);
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(producerOrdersProvider);
    ref.invalidate(listingsProvider);
    ref.invalidate(myListingsProvider);
  } catch (e) {
    if (context.mounted) showSnack(context, friendlyError(e));
  }
}
