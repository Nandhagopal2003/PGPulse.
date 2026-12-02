import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/demo_only_notice.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/providers.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref
        .watch(pgListingsProvider)
        .where((listing) => listing.status == PgListingStatus.pending)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const DemoOnlyNotice(
          message:
              'Demo-only admin controls. Listing decisions are stored on this phone and are not secure authorization.',
        ),
        const SizedBox(height: 12),
        Text(
          'Verification queue',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Review new PGs before they appear in tenant Explore.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        if (pending.isEmpty)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'Queue is clear',
            message: 'New PG submissions will appear here for review.',
          )
        else
          for (final listing in pending) ...[
            _ReviewCard(listing: listing),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.listing});

  final PgListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pg = listing.pg;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pg.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Owner: ${pg.ownerName} · ${pg.area}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const StatusChip(label: 'Pending', color: AppColors.due),
              ],
            ),
            const SizedBox(height: 12),
            const _VideoPlaceholder(),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusChip(
                  label: listing.hasTnebBill
                      ? 'TNEB bill submitted'
                      : 'TNEB bill needed',
                  color: listing.hasTnebBill
                      ? AppColors.paid
                      : AppColors.notice,
                ),
                StatusChip(
                  label: listing.ownerIdVerified
                      ? 'ID verified'
                      : 'ID check pending',
                  color: listing.ownerIdVerified
                      ? AppColors.paid
                      : AppColors.due,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${formatInr(pg.priceFrom)} / bed / month',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 2),
            Text(
              '${pg.floors} floors · ${pg.totalBeds} beds · '
              '${pg.bedsAvailable} available · '
              '${pg.sharing.map((type) => type.cardLabel).join(' / ')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _reject(context, ref),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _approve(context, ref),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final approved = ref
        .read(pgListingsProvider.notifier)
        .approve(listing.pg.id);
    if (approved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${listing.pg.name} is now live.')),
      );
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final reason = await _askRejectionReason(context);
    if (reason == null || !context.mounted) {
      return;
    }
    final rejected = ref
        .read(pgListingsProvider.notifier)
        .reject(listing.pg.id, reason);
    if (rejected && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${listing.pg.name} was rejected.')),
      );
    }
  }
}

Future<String?> _askRejectionReason(BuildContext context) async {
  var reason = '';
  return showDialog<String>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Reject this PG?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Give the owner a reason so they can fix it.'),
                const SizedBox(height: 12),
                TextField(
                  autofocus: true,
                  maxLength: 200,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'For example, upload a clear TNEB bill',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => setState(() => reason = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: reason.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(reason.trim()),
                child: const Text('Reject PG'),
              ),
            ],
          );
        },
      );
    },
  );
}

class _VideoPlaceholder extends StatelessWidget {
  const _VideoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 112,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.play_circle_outline, color: AppColors.primary, size: 34),
          SizedBox(height: 4),
          Text('Property video preview'),
        ],
      ),
    );
  }
}
