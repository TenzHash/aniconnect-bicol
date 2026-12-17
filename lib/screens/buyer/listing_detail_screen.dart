import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';
import 'supplier_profile_screen.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({super.key, required this.listing});
  final Listing listing;
  @override
  ConsumerState<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  late final _qty = TextEditingController(text: qty(widget.listing.minOrder));
  final _note = TextEditingController();
  bool _busy = false;

  Listing get l => widget.listing;

  Future<void> _request() async {
    final q = double.tryParse(_qty.text.trim());
    if (q == null || q <= 0) return showSnack(context, 'Enter a valid quantity');
    if (q < l.minOrder) {
      return showSnack(context, 'Minimum order is ${qty(l.minOrder)} ${l.unit}');
    }
    if (q > l.quantity) {
      return showSnack(context, 'Only ${qty(l.quantity)} ${l.unit} available');
    }
    setState(() => _busy = true);
    try {
      await ref.read(repoProvider).requestOrder(
            listingId: l.id,
            quantity: q,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      ref.invalidate(buyerOrdersProvider);
      if (!mounted) return;
      showSnack(context, 'Order request sent. The producer will confirm.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _report() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report this listing'),
        content: TextField(
          controller: c,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'What is wrong?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send report')),
        ],
      ),
    );
    if (ok != true || c.text.trim().isEmpty) return;
    try {
      await ref.read(repoProvider).reportListing(
          listingId: l.id, producerId: l.producerId, reason: c.text);
      if (mounted) showSnack(context, 'Report sent to the administrators');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    }
  }

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = double.tryParse(_qty.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l.productName), actions: [
        IconButton(
          tooltip: 'Report listing',
          icon: const Icon(Icons.flag_outlined),
          onPressed: _report,
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: ListingImage(l.imageUrl, size: 220)),
        const SizedBox(height: 16),
        Text('${peso.format(l.price)} / ${l.unit}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: kGreen)),
        Consumer(builder: (_, ref, __) {
          final recs = ref.watch(priceRecordsProvider).valueOrNull;
          if (recs == null) return const SizedBox.shrink();
          final name = l.productName.trim().toLowerCase();
          final match = recs
              .where((r) => r.commodity.trim().toLowerCase() == name && r.unit == l.unit)
              .toList();
          if (match.isEmpty) return const SizedBox.shrink();
          final r = match.first; // records arrive newest first
          final diff = l.price - r.price;
          final cmp = diff == 0
              ? 'same as the reference price'
              : '${peso.format(diff.abs())} ${diff > 0 ? 'above' : 'below'} the reference price';
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                'Reference: ${peso.format(r.price)}/${r.unit} '
                '(${r.source}, ${DateFormat.yMMMd().format(r.recordedAt)}), this listing is $cmp.',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          );
        }),
        const SizedBox(height: 8),
        _row('Category', l.categoryName),
        InkWell(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => SupplierProfileScreen(producerId: l.producerId))),
          child: _row('Producer', '${l.producerName ?? ''}  ›  view profile'),
        ),
        Consumer(builder: (_, ref, __) {
          final r = ref.watch(producerRatingProvider(l.producerId)).valueOrNull;
          if (r == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              const SizedBox(width: 150, child: Text('Rating', style: TextStyle(color: Colors.grey))),
              const Icon(Icons.star, size: 18, color: Colors.amber),
              Text(r.count == 0 ? ' No reviews yet' : ' ${r.average.toStringAsFixed(1)} (${r.count})'),
            ]),
          );
        }),
        _row('Location', l.municipalityName),
        _row('Available', '${qty(l.quantity)} ${l.unit}'),
        _row('Minimum order', '${qty(l.minOrder)} ${l.unit}'),
        _row('Harvest / catch date',
            l.harvestDate == null ? null : DateFormat.yMMMd().format(l.harvestDate!)),
        _row('Fulfillment', switch (l.fulfillment) {
          'pickup' => 'Pickup only',
          'delivery' => 'Delivery by arrangement',
          _ => 'Pickup / delivery by arrangement',
        }),
        _row('Pickup point', l.pickupPoint),
        if (l.description != null && l.description!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l.description!),
        ],
        const Divider(height: 32),
        Text('Request to order', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _qty,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Quantity (${l.unit})'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          decoration: const InputDecoration(labelText: 'Note to producer (optional)'),
        ),
        const SizedBox(height: 8),
        Text('Estimated total: ${peso.format(q * l.price)}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const Text('The final price is locked when you send the request. '
            'No payment is made in the app; arrange it with the producer.',
            style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _request,
          icon: const Icon(Icons.send),
          label: const Text('Send order request'),
        ),
      ]),
    );
  }

  Widget _row(String label, String? value) => value == null || value.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 150, child: Text(label, style: const TextStyle(color: Colors.grey))),
            Expanded(child: Text(value)),
          ]),
        );
}
