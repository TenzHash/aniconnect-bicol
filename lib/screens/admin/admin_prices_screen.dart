import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class AdminPricesScreen extends ConsumerWidget {
  const AdminPricesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(priceRecordsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reference prices')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add price'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const _AddPriceScreen())),
      ),
      body: AsyncBody<List<PriceRecord>>(
        value: records,
        onRetry: () => ref.invalidate(priceRecordsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No reference prices yet. Tap "Add price".',
                icon: Icons.price_change_outlined)
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final r = list[i];
                  return ListTile(
                    title: Text('${r.commodity} · ${peso.format(r.price)}/${r.unit}'),
                    subtitle: Text(
                        '${r.municipalityName ?? 'Region-wide'} · ${r.source} · '
                        '${DateFormat.yMMMd().format(r.recordedAt)}'),
                  );
                },
              ),
      ),
    );
  }
}

class _AddPriceScreen extends ConsumerStatefulWidget {
  const _AddPriceScreen();
  @override
  ConsumerState<_AddPriceScreen> createState() => _AddPriceScreenState();
}

class _AddPriceScreenState extends ConsumerState<_AddPriceScreen> {
  final _form = GlobalKey<FormState>();
  final _commodity = TextEditingController();
  final _price = TextEditingController();
  final _source = TextEditingController();
  String _unit = 'kg';
  int? _municipalityId;
  DateTime _date = DateTime.now();
  bool _busy = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(repoProvider).addPriceRecord(
            commodity: _commodity.text.trim(),
            unit: _unit,
            municipalityId: _municipalityId,
            price: double.parse(_price.text.trim()),
            source: _source.text.trim(),
            recordedAt: _date,
          );
      ref.invalidate(priceRecordsProvider);
      if (!mounted) return;
      showSnack(context, 'Price saved');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _commodity.dispose();
    _price.dispose();
    _source.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final munis = ref.watch(municipalitiesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Add reference price')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _commodity,
            decoration: const InputDecoration(labelText: 'Commodity (e.g. Tomato)'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Price (₱)'),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  return (n == null || n < 0) ? 'Enter a valid price' : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                value: _unit,
                decoration: const InputDecoration(labelText: 'Per'),
                items: const ['kg', 'sack', 'crate', 'piece']
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) => setState(() => _unit = v!),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          munis.maybeWhen(
            data: (list) => DropdownButtonFormField<int?>(
              value: _municipalityId,
              decoration: const InputDecoration(labelText: 'Municipality (optional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Region-wide')),
                ...list.map((m) => DropdownMenuItem<int?>(value: m.id, child: Text(m.label))),
              ],
              onChanged: (v) => setState(() => _municipalityId = v),
            ),
            orElse: () => const LinearProgressIndicator(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _source,
            decoration: const InputDecoration(
              labelText: 'Source',
              helperText: 'Required. Name the agency or enumerator the figure came from.',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'A source is required' : null,
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text('Price as of ${DateFormat.yMMMd().format(_date)}'),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save price'),
          ),
        ]),
      ),
    );
  }
}
