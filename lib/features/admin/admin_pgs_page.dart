import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/local_image.dart';
import 'package:pgpulse/core/widgets/demo_only_notice.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class AdminPgsPage extends ConsumerWidget {
  const AdminPgsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(pgListingsProvider);
    final applications = ref.watch(ownerApplicationsProvider);
    final owner = ref.watch(ownerPgProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const DemoOnlyNotice(
          message:
              'Demo-only admin view. Listing status is local to this phone and is not secure authorization.',
        ),
        const SizedBox(height: 12),
        Text('All PGs', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${listings.length} listings · status and available beds',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        if (listings.isEmpty)
          const EmptyState(
            icon: Icons.apartment_outlined,
            title: 'No PGs yet',
            message: 'New PG submissions will show here.',
          )
        else
          for (final listing in listings) ...[
            _PgCard(
              listing: listing,
              pg: listing.pg.id == owner.id ? owner : listing.pg,
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 18),
        Text(
          'Owner applications',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Pending, approved and rejected applications with review history.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),
        for (final application in applications) ...[
          _OwnerApplicationCard(application: application),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _OwnerApplicationCard extends ConsumerWidget {
  const _OwnerApplicationCard({required this.application});

  final OwnerApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = switch (application.status) {
      OwnerApplicationStatus.pending => AppColors.due,
      OwnerApplicationStatus.approved => AppColors.paid,
      OwnerApplicationStatus.rejected => AppColors.vacant,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                  label: switch (application.status) {
                    OwnerApplicationStatus.pending => 'Pending',
                    OwnerApplicationStatus.approved => 'Approved',
                    OwnerApplicationStatus.rejected => 'Rejected',
                  },
                  color: statusColor,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${application.ownerName} · ${application.mobile} · ${application.email}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(application.address),
            Text(
              '${application.buildingCount} building(s) · ${application.photoPaths.length} photo(s) · ${application.documentPaths.length} document(s)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Verification: ${application.verificationDetails}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (application.photoPaths.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: application.photoPaths.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: localImage(
                      application.photoPaths[index],
                      width: 132,
                      height: 96,
                    ),
                  ),
                ),
              ),
            ],
            if (application.reviewNote case final note?) ...[
              const SizedBox(height: 8),
              Text(
                'Review note: $note',
                style: TextStyle(color: AppColors.vacant),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'History: ${application.history.map((item) => switch (item.status) {
                OwnerApplicationStatus.pending => 'Pending',
                OwnerApplicationStatus.approved => 'Approved',
                OwnerApplicationStatus.rejected => 'Rejected',
              }).join(' → ')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (application.status == OwnerApplicationStatus.pending) ...[
              const SizedBox(height: 12),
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
      ),
    );
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final reviewed = ref
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    if (!reviewed || !context.mounted) {
      return;
    }
    final approved = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.id == application.id)
        .firstOrNull;
    if (approved == null) {
      return;
    }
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
        return AlertDialog(
          title: const Text('Reject owner application'),
          content: TextField(
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason'),
            onChanged: (text) => value = text,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(value.trim()),
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );
    if (reason != null && reason.isNotEmpty) {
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

class _PgCard extends StatelessWidget {
  const _PgCard({required this.listing, required this.pg});

  final PgListing listing;
  final Pg pg;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (listing.status) {
      PgListingStatus.pending => AppColors.due,
      PgListingStatus.live => AppColors.paid,
      PgListingStatus.rejected => AppColors.vacant,
    };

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
                  child: Text(
                    pg.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(
                  label: switch (listing.status) {
                    PgListingStatus.pending => 'Pending',
                    PgListingStatus.live => 'Live',
                    PgListingStatus.rejected => 'Rejected',
                  },
                  color: statusColor,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${pg.area} · ${pg.ownerName}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${pg.totalBeds} beds · ${pg.bedsAvailable} available · '
              '${formatInr(pg.priceFrom)} / month',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (listing.rejectionReason case final reason?) ...[
              const SizedBox(height: 8),
              Text(
                'Reason: $reason',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
