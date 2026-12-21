import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/providers.dart';

class AdminPgsPage extends ConsumerStatefulWidget {
  const AdminPgsPage({super.key});

  @override
  ConsumerState<AdminPgsPage> createState() => _AdminPgsPageState();
}

class _AdminPgsPageState extends ConsumerState<AdminPgsPage> {
  final _search = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listings = ref.watch(pgListingsProvider);
    final owner = ref.watch(ownerPgProvider);
    final query = _search.text.trim().toLowerCase();
    final filtered = [
      for (final listing in listings)
        if ((query.isEmpty ||
                listing.pg.name.toLowerCase().contains(query) ||
                listing.pg.area.toLowerCase().contains(query) ||
                listing.pg.ownerName.toLowerCase().contains(query)) &&
            (_filter == 'All' ||
                (_filter == 'Active' &&
                    listing.status == PgListingStatus.live) ||
                (_filter == 'Pending' &&
                    listing.status == PgListingStatus.pending) ||
                (_filter == 'Suspended' &&
                    listing.status == PgListingStatus.rejected)))
          listing,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('All PGs', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${filtered.length} listings',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search PG, area, or owner',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in const [
                'All',
                'Active',
                'Pending',
                'Suspended',
              ]) ...[
                ChoiceChip(
                  label: Text(filter),
                  selected: _filter == filter,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = filter),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const EmptyState(
            icon: Icons.apartment_outlined,
            title: 'No PGs yet',
            message: 'New PG submissions will show here.',
          )
        else
          for (final listing in filtered) ...[
            InkWell(
              onTap: () => _openDetails(context, ref, listing),
              borderRadius: BorderRadius.circular(14),
              child: _PgCard(
                listing: listing,
                pg: listing.pg.id == owner.id ? owner : listing.pg,
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Future<void> _openDetails(
    BuildContext context,
    WidgetRef ref,
    PgListing listing,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    listing.pg.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${listing.pg.ownerName} · ${listing.pg.ownerPhone ?? ''}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (listing.status == PgListingStatus.pending)
              FilledButton(
                onPressed: () {
                  ref.read(pgListingsProvider.notifier).approve(listing.pg.id);
                  Navigator.of(context).pop();
                },
                child: const Text('Approve'),
              )
            else
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text(
                  listing.status == PgListingStatus.live ? 'Suspend' : 'Verify',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PgCard extends StatelessWidget {
  const _PgCard({required this.listing, required this.pg});

  final PgListing listing;
  final Pg pg;

  @override
  Widget build(BuildContext context) {
    final occupancy = pg.totalBeds == 0
        ? 0
        : ((pg.totalBeds - pg.bedsAvailable) * 100 / pg.totalBeds).round();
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
              '${pg.occupiedBeds == null ? '$occupancy% occupied' : '${pg.occupiedBeds} occupied'}'
              ' · ${pg.totalBeds} capacity'
              '${pg.priceFrom > 0 ? ' · ${formatInr(pg.priceFrom)} / month' : ''}',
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
