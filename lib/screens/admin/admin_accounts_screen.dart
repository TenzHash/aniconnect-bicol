import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class AdminAccountsScreen extends ConsumerStatefulWidget {
  const AdminAccountsScreen({super.key});
  @override
  ConsumerState<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends ConsumerState<AdminAccountsScreen> {
  bool _unverifiedOnly = true;

  Future<void> _toggle(Profile p) async {
    try {
      await ref.read(repoProvider).setVerified(p.id, !p.verified);
      ref.invalidate(adminProfilesProvider);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(adminProfilesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Verify accounts'), actions: [
        FilterChip(
          label: const Text('Unverified only'),
          selected: _unverifiedOnly,
          onSelected: (v) => setState(() => _unverifiedOnly = v),
        ),
        const SizedBox(width: 12),
      ]),
      body: AsyncBody<List<Profile>>(
        value: profiles,
        onRetry: () => ref.invalidate(adminProfilesProvider),
        builder: (all) {
          final list = _unverifiedOnly ? all.where((p) => !p.verified).toList() : all;
          if (list.isEmpty) {
            return const EmptyState('Nothing to review', icon: Icons.verified_outlined);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(adminProfilesProvider.future),
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = list[i];
                return ListTile(
                  leading: Icon(p.verified ? Icons.verified : Icons.person_outline,
                      color: p.verified ? Colors.green : Colors.grey),
                  title: Text(p.displayName),
                  subtitle: Text('${p.role} · ${p.fullName}${p.phone == null ? '' : ' · ${p.phone}'}'),
                  trailing: p.verified
                      ? OutlinedButton(onPressed: () => _toggle(p), child: const Text('Revoke'))
                      : FilledButton(onPressed: () => _toggle(p), child: const Text('Verify')),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
