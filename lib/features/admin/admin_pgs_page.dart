import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/demo_only_notice.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/providers.dart';

class AdminPgsPage extends ConsumerWidget {
  const AdminPgsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(pgListingsProvider);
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
      ],
    );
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
