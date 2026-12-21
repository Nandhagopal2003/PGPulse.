import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/core/widgets/stat_card.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg_listing.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/models/rent_ledger.dart';
import 'package:pgpulse/data/providers.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(pgListingsProvider);
    final live = listings
        .where((listing) => listing.status == PgListingStatus.live)
        .toList();
    final tenants = ref.watch(tenantsProvider).where((tenant) => !tenant.left);
    final applications = ref.watch(ownerApplicationsProvider);
    final pendingApplications = applications
        .where(
          (application) => application.status == OwnerApplicationStatus.pending,
        )
        .length;
    final areas = <String, int>{};
    for (final listing in live) {
      areas.update(listing.pg.area, (value) => value + 1, ifAbsent: () => 1);
    }
    final topAreas = areas.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'PGPulse Admin',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            StatCard(
              label: 'Total PGs',
              value: '${live.length}',
              icon: Icons.apartment_outlined,
              color: AppColors.primary,
            ),
            StatCard(
              label: 'Active Tenants',
              value: '${tenants.length}',
              icon: Icons.people_outline,
              color: AppColors.paid,
            ),
            StatCard(
              label: 'Monthly Revenue',
              value: _monthlyRevenue(ref),
              icon: Icons.payments_outlined,
              color: AppColors.accent,
            ),
            StatCard(
              label: 'Pending Approvals',
              value: '$pendingApplications',
              icon: Icons.fact_check_outlined,
              color: AppColors.notice,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text('Area Performance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: topAreas.isEmpty
                ? const Text('No live PG areas yet.')
                : Column(
                    children: [
                      for (final area in topAreas.take(4)) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                area.key,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            StatusChip(
                              label:
                                  '${area.value} PG${area.value == 1 ? '' : 's'}',
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        if (area != topAreas.take(4).last)
                          const Divider(height: 18),
                      ],
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (applications.isEmpty && listings.isEmpty)
          const EmptyState(
            icon: Icons.timeline,
            title: 'No activity yet',
            message: 'PG submissions and owner applications will appear here.',
          )
        else
          Card(
            child: Column(
              children: [
                for (final application in applications.take(3))
                  ListTile(
                    leading: const Icon(
                      Icons.person_add_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(application.businessName),
                    subtitle: Text(_applicationStatus(application.status)),
                    trailing: StatusChip(
                      label: _applicationStatus(application.status),
                      color:
                          application.status == OwnerApplicationStatus.pending
                          ? AppColors.notice
                          : application.status ==
                                OwnerApplicationStatus.approved
                          ? AppColors.paid
                          : AppColors.vacant,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _applicationStatus(OwnerApplicationStatus status) => switch (status) {
  OwnerApplicationStatus.pending => 'Pending',
  OwnerApplicationStatus.approved => 'Approved',
  OwnerApplicationStatus.rejected => 'Rejected',
};

String _monthlyRevenue(WidgetRef ref) {
  final ledger = ref.read(rentLedgerProvider);
  final rows = ref.read(rentRowsProvider);
  final paid = rows
      .where(
        (row) =>
            ledger
                .marks[RentLedger.keyFor(row.tenant.id, ledger.month)]
                ?.status ==
            RentCollectionStatus.paid,
      )
      .fold<int>(0, (sum, row) => sum + row.amount);
  return formatInr(paid);
}
