import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers.dart';
import '../shared/widgets.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(adminReportsProvider);

    Future<void> run(Future<void> Function() fn) async {
      try {
        await fn();
        ref.invalidate(adminReportsProvider);
        ref.invalidate(adminListingsProvider);
        ref.invalidate(listingsProvider);
      } catch (e) {
        if (context.mounted) showSnack(context, friendlyError(e));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reported listings')),
      body: AsyncBody<List<AdminReport>>(
        value: reports,
        onRetry: () => ref.invalidate(adminReportsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState('No reports', icon: Icons.flag_outlined)
            : RefreshIndicator(
                onRefresh: () async => ref.refresh(adminReportsProvider.future),
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final r = list[i];
                    final open = r.status == 'open';
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                                child: Text(r.listingName ?? 'Account report',
                                    style: Theme.of(context).textTheme.titleMedium)),
                            Chip(
                              label: Text(r.status),
                              visualDensity: VisualDensity.compact,
                            ),
                          ]),
                          Text('Producer: ${r.reportedName ?? '-'}'),
                          Text('Reported by: ${r.reporterName ?? '-'}'),
                          const SizedBox(height: 4),
                          Text(r.reason),
                          Text(DateFormat.yMMMd().add_jm().format(r.createdAt),
                              style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          if (open) ...[
                            const SizedBox(height: 8),
                            Wrap(spacing: 8, children: [
                              if (r.listingId != null)
                                FilledButton(
                                  onPressed: () => run(() async {
                                    final repo = ref.read(repoProvider);
                                    await repo.updateListing(r.listingId!, {'status': 'hidden'});
                                    await repo.setReportStatus(r.id, 'resolved');
                                  }),
                                  child: const Text('Hide listing'),
                                ),
                              OutlinedButton(
                                onPressed: () =>
                                    run(() => ref.read(repoProvider).setReportStatus(r.id, 'resolved')),
                                child: const Text('Resolve'),
                              ),
                              TextButton(
                                onPressed: () =>
                                    run(() => ref.read(repoProvider).setReportStatus(r.id, 'dismissed')),
                                child: const Text('Dismiss'),
                              ),
                            ]),
                          ],
                        ]),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
