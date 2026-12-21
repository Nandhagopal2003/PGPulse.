import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/rent_ledger.dart';
import 'package:pgpulse/data/providers.dart';

class AdminRevenuePage extends ConsumerStatefulWidget {
  const AdminRevenuePage({super.key});

  @override
  ConsumerState<AdminRevenuePage> createState() => _AdminRevenuePageState();
}

class _AdminRevenuePageState extends ConsumerState<AdminRevenuePage> {
  String _period = 'This Month';

  @override
  Widget build(BuildContext context) {
    final listings = ref.watch(pgListingsProvider);
    final tenants = ref.watch(tenantsProvider);
    final ledger = ref.watch(rentLedgerProvider);
    final rows = ref.watch(rentRowsProvider);

    var collected = 0;
    var pending = 0;
    for (final row in rows) {
      final mark = ledger.marks[RentLedger.keyFor(row.tenant.id, ledger.month)];
      if (mark?.status == RentCollectionStatus.paid) {
        collected += row.amount;
      } else {
        pending += row.amount;
      }
    }

    final breakdown = [
      for (final listing in listings)
        _PgRevenue(
          name: listing.pg.name,
          collected: rows
              .where((row) {
                final tenant = row.tenant;
                if (tenant.pgId != listing.pg.id) return false;
                final mark =
                    ledger.marks[RentLedger.keyFor(tenant.id, ledger.month)];
                return mark?.status == RentCollectionStatus.paid;
              })
              .fold<int>(0, (sum, row) => sum + row.amount),
          pending: rows
              .where((row) {
                final tenant = row.tenant;
                if (tenant.pgId != listing.pg.id) return false;
                final mark =
                    ledger.marks[RentLedger.keyFor(tenant.id, ledger.month)];
                return mark?.status != RentCollectionStatus.paid;
              })
              .fold<int>(0, (sum, row) => sum + row.amount),
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Revenue', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final period in const [
                'This Month',
                'Last 3 Months',
                'All Time',
              ]) ...[
                ChoiceChip(
                  label: Text(period),
                  selected: _period == period,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _period = period),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _period,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: 6),
              Text(
                formatInr(collected),
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                '${tenants.length} tenants · ${formatInr(pending)} pending',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'PG-wise Breakdown',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (breakdown.isEmpty)
          const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No revenue data',
            message: 'PG and rent records will appear here.',
          )
        else
          for (final item in breakdown) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppDecorations.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StatusChip(
                        label: item.pending == 0 ? 'Settled' : 'Pending',
                        color: item.pending == 0
                            ? AppColors.paid
                            : AppColors.notice,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Collected\n${formatInr(item.collected)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Pending\n${formatInr(item.pending)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _PgRevenue {
  const _PgRevenue({
    required this.name,
    required this.collected,
    required this.pending,
  });

  final String name;
  final int collected;
  final int pending;
}
