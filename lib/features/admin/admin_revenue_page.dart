import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/demo_only_notice.dart';
import 'package:pgpulse/data/providers.dart';

class AdminRevenuePage extends ConsumerWidget {
  const AdminRevenuePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(pgListingsProvider);
    final owner = ref.watch(ownerPgProvider);
    final bookings = ref.watch(bookingsProvider);
    final tenants = ref.watch(tenantsProvider);
    final plan = ref.watch(planProvider);
    final now = DateTime.now();
    final bookingsThisMonth = bookings
        .where(
          (booking) =>
              booking.moveIn.year == now.year &&
              booking.moveIn.month == now.month,
        )
        .length;
    final totalBeds = listings.fold<int>(
      0,
      (total, listing) =>
          total +
          (listing.pg.id == owner.id ? owner.totalBeds : listing.pg.totalBeds),
    );
    final totalOwners = listings
        .map((listing) => listing.pg.ownerName)
        .toSet()
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const DemoOnlyNotice(
          message:
              'Simulated demo statistics only. Revenue figures are sample data, not verified platform income.',
        ),
        const SizedBox(height: 12),
        Text('Revenue', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Platform income · last six months',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricCard(label: 'PGs', value: '${listings.length}'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(label: 'Beds', value: '$totalBeds'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: 'Bookings',
                value: '$bookingsThisMonth',
                caption: 'this month',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(label: 'Owners', value: '$totalOwners'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(label: 'Tenants', value: '${tenants.length}'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: 'Plan',
                value: plan == PgPlan.pro ? 'Pro' : 'Free',
                caption: 'demo',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            title: const Text('Owner subscription'),
            subtitle: Text(
              '${plan == PgPlan.pro ? 'Pro' : 'Free'} · local simulated plan',
            ),
            trailing: TextButton(
              onPressed: () => _changePlan(context, ref, plan),
              child: Text(plan == PgPlan.pro ? 'Set Free' : 'Set Pro'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Income by source',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Amounts in thousands of rupees',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                const _RevenueLegend(),
                const SizedBox(height: 8),
                SizedBox(
                  height: 224,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 20,
                      minY: 0,
                      gridData: const FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 5,
                      ),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: 5,
                            getTitlesWidget: (value, meta) => SideTitleWidget(
                              meta: meta,
                              child: Text(
                                '₹${value.toInt()}k',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(fontSize: 9),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= _revenue.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  _revenue[index].month,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall?.copyWith(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var index = 0; index < _revenue.length; index++)
                          BarChartGroupData(
                            x: index,
                            barsSpace: 2,
                            barRods: [
                              BarChartRodData(
                                toY: _revenue[index].placementFees,
                                color: AppColors.primary,
                                width: 7,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              BarChartRodData(
                                toY: _revenue[index].bedHoldFees,
                                color: AppColors.accent,
                                width: 7,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              BarChartRodData(
                                toY: _revenue[index].featuredListings,
                                color: AppColors.paid,
                                width: 7,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _changePlan(
    BuildContext context,
    WidgetRef ref,
    PgPlan current,
  ) async {
    final next = current == PgPlan.pro ? PgPlan.free : PgPlan.pro;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set the local plan to ${next.name.toUpperCase()}?'),
        content: const Text(
          'This changes only the simulated subscription on this phone. No payment is processed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(planProvider.notifier).setPlan(next);
    }
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, this.caption});

  final String label;
  final String value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: AppColors.primary),
              ),
            ),
            if (caption != null)
              Text(
                caption!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 9),
              ),
          ],
        ),
      ),
    );
  }
}

class _RevenueLegend extends StatelessWidget {
  const _RevenueLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: const [
        _LegendItem(color: AppColors.primary, label: 'Placement'),
        _LegendItem(color: AppColors.accent, label: 'Bed hold'),
        _LegendItem(color: AppColors.paid, label: 'Featured'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox(width: 8, height: 8),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _MonthlyRevenue {
  const _MonthlyRevenue(
    this.month, {
    required this.placementFees,
    required this.bedHoldFees,
    required this.featuredListings,
  });

  final String month;
  final double placementFees;
  final double bedHoldFees;
  final double featuredListings;
}

const _revenue = [
  _MonthlyRevenue(
    'Jul',
    placementFees: 6.4,
    bedHoldFees: 2.4,
    featuredListings: 1.2,
  ),
  _MonthlyRevenue(
    'Aug',
    placementFees: 8.2,
    bedHoldFees: 3.2,
    featuredListings: 1.8,
  ),
  _MonthlyRevenue(
    'Sep',
    placementFees: 9.1,
    bedHoldFees: 3.8,
    featuredListings: 1.6,
  ),
  _MonthlyRevenue(
    'Oct',
    placementFees: 10.4,
    bedHoldFees: 4.6,
    featuredListings: 2.4,
  ),
  _MonthlyRevenue(
    'Nov',
    placementFees: 12.6,
    bedHoldFees: 5.1,
    featuredListings: 3.1,
  ),
  _MonthlyRevenue(
    'Dec',
    placementFees: 15.2,
    bedHoldFees: 6.8,
    featuredListings: 3.8,
  ),
];
