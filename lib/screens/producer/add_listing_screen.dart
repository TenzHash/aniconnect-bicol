import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart' show qty;

class AddListingScreen extends ConsumerStatefulWidget {
  const AddListingScreen({super.key, this.existing});
  final Listing? existing;
  @override
  ConsumerState<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends ConsumerState<AddListingScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _min = TextEditingController(text: '1');
  final _pickup = TextEditingController();
  String _unit = 'kg';
  String _fulfillment = 'both';
  int? _categoryId;
  int? _municipalityId;
  DateTime? _harvest;
  File? _image;
  bool _busy = false;

  static const units = ['kg', 'sack', 'crate', 'piece'];

  @override
  void initState() {
    super.initState();
    _municipalityId = ref.read(profileProvider).valueOrNull?.municipalityId;
    final e = widget.existing;
    if (e != null) {
      _name.text = e.productName;
      _desc.text = e.description ?? '';
      _qty.text = qty(e.quantity);
      _price.text = e.price.toString();
      _min.text = qty(e.minOrder);
      _pickup.text = e.pickupPoint ?? '';
      if (units.contains(e.unit)) _unit = e.unit;
      _fulfillment = e.fulfillment;
      _categoryId = e.categoryId;
      _municipalityId = e.municipalityId ?? _municipalityId;
      _harvest = e.harvestDate;
    }
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
    if (x != null) setState(() => _image = File(x.path));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final repo = ref.read(repoProvider);
      final url = _image == null ? null : await repo.uploadImage(_image!);
      final data = <String, dynamic>{
        'product_name': _name.text.trim(),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'image_url': url,
        'category_id': _categoryId,
        'municipality_id': _municipalityId,
        'quantity': double.parse(_qty.text.trim()),
        'unit': _unit,
        'price': double.parse(_price.text.trim()),
        'min_order': double.parse(_min.text.trim()),
        'harvest_date': _harvest == null ? null : DateFormat('yyyy-MM-dd').format(_harvest!),
        'pickup_point': _pickup.text.trim().isEmpty ? null : _pickup.text.trim(),
        'fulfillment': _fulfillment,
      };
      if (widget.existing != null) {
        if (url == null) data.remove('image_url'); // keep the current photo
        await repo.updateListing(widget.existing!.id, data);
      } else {
        await repo.createListing(data);
      }
      ref.invalidate(myListingsProvider);
      ref.invalidate(listingsProvider);
      if (!mounted) return;
      showSnack(context, widget.existing == null ? 'Listing published' : 'Listing updated');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _num(String? v) {
    final n = double.tryParse(v?.trim() ?? '');
    return (n == null || n < 0) ? 'Enter a valid number' : null;
  }

  @override
  void dispose() {
    for (final c in [_name, _desc, _qty, _price, _min, _pickup]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final munis = ref.watch(municipalitiesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add product' : 'Edit product')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          GestureDetector(
            onTap: _pick,
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                  color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
              child: _image == null && widget.existing?.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(widget.existing!.imageUrl!,
                          fit: BoxFit.cover, width: double.infinity))
                  : _image == null
                  ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.add_a_photo_outlined, size: 40),
                      Text('Add product photo'),
                    ])
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(_image!, fit: BoxFit.cover, width: double.infinity)),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Product name (e.g. Fresh Tomatoes)'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          cats.maybeWhen(
            data: (list) => DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: list.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
              onChanged: (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? 'Select a category' : null,
            ),
            orElse: () => const LinearProgressIndicator(),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: _qty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Available quantity'),
                validator: _num,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                value: _unit,
                decoration: const InputDecoration(labelText: 'Unit'),
                items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                onChanged: (v) => setState(() => _unit = v!),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Price per $_unit (₱)'),
                validator: _num,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _min,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Min. order ($_unit)'),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  return (n == null || n <= 0) ? 'Must be above 0' : null;
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          munis.maybeWhen(
            data: (list) => DropdownButtonFormField<int>(
              value: _municipalityId,
              decoration: const InputDecoration(labelText: 'Municipality'),
              items: list.map((m) => DropdownMenuItem(value: m.id, child: Text(m.label))).toList(),
              onChanged: (v) => setState(() => _municipalityId = v),
              validator: (v) => v == null ? 'Select a municipality' : null,
            ),
            orElse: () => const LinearProgressIndicator(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pickup,
            decoration: const InputDecoration(
              labelText: 'Public pickup point / barangay',
              helperText: 'Do not enter your home address.',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _fulfillment,
            decoration: const InputDecoration(labelText: 'Fulfillment'),
            items: const [
              DropdownMenuItem(value: 'both', child: Text('Pickup or delivery')),
              DropdownMenuItem(value: 'pickup', child: Text('Pickup only')),
              DropdownMenuItem(value: 'delivery', child: Text('Delivery only')),
            ],
            onChanged: (v) => setState(() => _fulfillment = v!),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(_harvest == null
                ? 'Harvest / catch date (optional)'
                : DateFormat.yMMMd().format(_harvest!)),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 60)),
                lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (d != null) setState(() => _harvest = d);
            },
          ),
          TextFormField(
            controller: _desc,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Description (optional)'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(widget.existing == null ? 'Publish listing' : 'Save changes'),
          ),
        ]),
      ),
    );
  }
}
