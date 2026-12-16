import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import 'widgets.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _business = TextEditingController();
  int? _muni;
  bool _loaded = false;
  bool _busy = false;

  void _fill(Profile p) {
    if (_loaded) return;
    _loaded = true;
    _name.text = p.fullName;
    _phone.text = p.phone ?? '';
    _business.text = p.businessName ?? '';
    _muni = p.municipalityId;
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref.read(repoProvider).updateProfile(
            fullName: _name.text.trim(),
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            businessName: _business.text.trim().isEmpty ? null : _business.text.trim(),
            municipalityId: _muni,
          );
      ref.invalidate(profileProvider);
      if (mounted) showSnack(context, 'Profile saved');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final munis = ref.watch(municipalitiesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: () => ref.read(repoProvider).signOut(),
        ),
      ]),
      body: AsyncBody<Profile?>(
        value: profile,
        builder: (p) {
          if (p == null) return const EmptyState('No profile');
          _fill(p);
          return ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Chip(label: Text(p.role.toUpperCase())),
              const SizedBox(width: 8),
              p.verified
                  ? const Chip(
                      avatar: Icon(Icons.verified, color: Colors.green, size: 18),
                      label: Text('Verified'))
                  : const Chip(label: Text('Not yet verified')),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 12),
            TextField(
                controller: _business,
                decoration: const InputDecoration(labelText: 'Farm / business name')),
            const SizedBox(height: 12),
            TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile number')),
            const SizedBox(height: 12),
            munis.when(
              data: (list) => DropdownButtonFormField<int>(
                value: _muni,
                decoration: const InputDecoration(labelText: 'Municipality'),
                items: list
                    .map((m) => DropdownMenuItem(value: m.id, child: Text(m.label)))
                    .toList(),
                onChanged: (v) => setState(() => _muni = v),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(friendlyError(e)),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: const Text('Save changes')),
          ]);
        },
      ),
    );
  }
}
