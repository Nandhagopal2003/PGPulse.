import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class AdminApprovalsPage extends ConsumerStatefulWidget {
  const AdminApprovalsPage({super.key});

  @override
  ConsumerState<AdminApprovalsPage> createState() => _AdminApprovalsPageState();
}

class _AdminApprovalsPageState extends ConsumerState<AdminApprovalsPage> {
  OwnerApplicationStatus _filter = OwnerApplicationStatus.pending;

  @override
  Widget build(BuildContext context) {
    final pendingListings = [
      for (final listing in ref.watch(pgListingsProvider))
        if (listing.status == PgListingStatus.pending) listing,
    ];
    final applications = [
      for (final application in ref.watch(ownerApplicationsProvider))
        if (application.status == _filter) application,
    ]..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Owner Approvals',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        if (_filter == OwnerApplicationStatus.pending &&
            pendingListings.isEmpty)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'Queue is clear',
            message: 'There are no PG listings waiting for review.',
          ),
        if (_filter == OwnerApplicationStatus.pending &&
            pendingListings.isNotEmpty) ...[
          Text(
            'Pending PG listings',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final listing in pendingListings) ...[
            _PgListingCard(listing: listing),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final status in const [
                OwnerApplicationStatus.pending,
                OwnerApplicationStatus.approved,
                OwnerApplicationStatus.rejected,
              ]) ...[
                ChoiceChip(
                  label: Text(_statusLabel(status)),
                  selected: _filter == status,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = status),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (applications.isEmpty)
          EmptyState(
            icon: Icons.verified_outlined,
            title: 'No ${_statusLabel(_filter).toLowerCase()} applications',
            message: 'Owner applications with this status will appear here.',
          )
        else
          for (final application in applications) ...[
            _ApplicationCard(application: application),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ApplicationCard extends ConsumerWidget {
  const _ApplicationCard({required this.application});

  final OwnerApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = switch (application.status) {
      OwnerApplicationStatus.pending => AppColors.notice,
      OwnerApplicationStatus.approved => AppColors.paid,
      OwnerApplicationStatus.rejected => AppColors.vacant,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  application.businessName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(
                label: _statusLabel(application.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${application.ownerName} · ${application.mobile}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(
                label: '${application.photoPaths.length} photo(s)',
                color: application.photoPaths.isEmpty
                    ? AppColors.notice
                    : AppColors.paid,
              ),
              StatusChip(
                label: '${application.documentPaths.length} document(s)',
                color: application.documentPaths.isEmpty
                    ? AppColors.notice
                    : AppColors.paid,
              ),
            ],
          ),
          if (application.status == OwnerApplicationStatus.pending) ...[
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
        ],
      ),
    );
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final reviewed = ref
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    if (!reviewed) return;
    final approved = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.id == application.id)
        .firstOrNull;
    if (approved == null || !context.mounted) return;
    try {
      await ref.read(authProvider.notifier).activateApprovedOwner(approved);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Owner account activated.')),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        var value = '';
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Reject owner application'),
            content: TextField(
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason'),
              onChanged: (text) {
                value = text;
                setState(() {});
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: value.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(value.trim()),
                child: const Text('Reject'),
              ),
            ],
          ),
        );
      },
    );
    if (reason != null) {
      ref
          .read(ownerApplicationsProvider.notifier)
          .review(
            application.id,
            OwnerApplicationStatus.rejected,
            note: reason,
          );
    }
  }
}

String _statusLabel(OwnerApplicationStatus status) => switch (status) {
  OwnerApplicationStatus.pending => 'Pending',
  OwnerApplicationStatus.approved => 'Approved',
  OwnerApplicationStatus.rejected => 'Rejected',
};

class _PgListingCard extends ConsumerWidget {
  const _PgListingCard({required this.listing});

  final PgListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  listing.pg.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const StatusChip(label: 'Pending', color: AppColors.notice),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Owner: ${listing.pg.ownerName} · ${listing.pg.area}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            '${listing.pg.totalBeds} bed capacity'
            '${listing.pg.occupiedBeds == null ? '' : ' · ${listing.pg.occupiedBeds} occupied'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          const StatusChip(
            label: 'Property video preview',
            color: AppColors.primary,
          ),
          const SizedBox(height: 8),
          Text(
            '${listing.pg.totalBeds} beds',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(
                label: listing.hasTnebBill
                    ? 'TNEB bill submitted'
                    : 'TNEB bill needed',
                color: listing.hasTnebBill ? AppColors.paid : AppColors.notice,
              ),
              StatusChip(
                label: listing.ownerIdVerified
                    ? 'ID verified'
                    : 'ID check pending',
                color: listing.ownerIdVerified ? AppColors.paid : AppColors.due,
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                  onPressed: () {
                    final approved = ref
                        .read(pgListingsProvider.notifier)
                        .approve(listing.pg.id);
                    if (approved && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${listing.pg.name} is now live.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        var value = '';
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Reject this PG?'),
            content: TextField(
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'For example, upload a clear TNEB bill',
              ),
              onChanged: (text) {
                value = text;
                setState(() {});
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: value.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(value.trim()),
                child: const Text('Reject PG'),
              ),
            ],
          ),
        );
      },
    );
    if (reason == null) return;
    ref.read(pgListingsProvider.notifier).reject(listing.pg.id, reason);
  }
}
