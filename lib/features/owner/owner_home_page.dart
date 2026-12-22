import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/stat_card.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/tenant_request.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/owner/complaints_page.dart';
import 'package:pgpulse/features/owner/tenant_requests_page.dart';

class OwnerHomePage extends ConsumerStatefulWidget {
  const OwnerHomePage({super.key});

  @override
  ConsumerState<OwnerHomePage> createState() => _OwnerHomePageState();
}

class _OwnerHomePageState extends ConsumerState<OwnerHomePage> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final pg = ref.watch(currentOwnerPgProvider);
    final roomIds = ref
        .watch(roomsProvider)
        .where((room) => room.pgId == pg.id)
        .map((room) => room.id)
        .toSet();
    final beds = ref
        .watch(ownerBedsProvider)
        .where((bed) => roomIds.contains(bed.roomId))
        .toList();
    final tenants = ref
        .watch(tenantsProvider)
        .where((tenant) => tenant.pgId == pg.id && !tenant.left)
        .toList();
    final total = beds.length;
    final occupied = beds.where((bed) => bed.status != BedStatus.vacant).length;
    final vacant = total - occupied;
    final due = beds.where((bed) => bed.status == BedStatus.due).length;
    final complaints = ref
        .watch(complaintsProvider)
        .where((item) => item.pgId == pg.id)
        .toList();
    final requests = ref
        .watch(tenantRequestsProvider)
        .where((item) => item.pgId == pg.id)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Total beds',
                value: '$total',
                icon: Icons.bed_outlined,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Occupied',
                value: '$occupied',
                icon: Icons.person_outline,
                color: AppColors.paid,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Vacant',
                value: '$vacant',
                icon: Icons.door_front_door_outlined,
                color: AppColors.vacant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Due',
                value: '$due',
                icon: Icons.schedule,
                color: AppColors.due,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: 'Activities',
                selected: _filter == 0,
                onTap: () => setState(() => _filter = 0),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Expenses & Profit',
                selected: _filter == 1,
                onTap: () => setState(() => _filter = 1),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Requests & Complaints',
                selected: _filter == 2,
                onTap: () => setState(() => _filter = 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_filter == 0)
          _ActivitiesContent(
            total: total,
            occupied: occupied,
            vacant: vacant,
            tenants: tenants,
          )
        else if (_filter == 1)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: const Text('No expense entries for this month'),
          )
        else
          _RequestsContent(requests: requests, complaints: complaints),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.text,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ActivitiesContent extends StatelessWidget {
  const _ActivitiesContent({
    required this.total,
    required this.occupied,
    required this.vacant,
    required this.tenants,
  });
  final int total;
  final int occupied;
  final int vacant;
  final List<dynamic> tenants;

  @override
  Widget build(BuildContext context) {
    final rate = total == 0 ? 0.0 : occupied / total;
    final noticeCount = tenants
        .where((tenant) => tenant.checkOut != null)
        .length;
    final checkOutDates = [
      for (final tenant in tenants)
        if (tenant.checkOut != null) tenant.checkOut as DateTime,
    ]..sort();
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Occupancy', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Metric('Occupied Beds', '$occupied')),
                  Expanded(child: _Metric('Available Beds', '$vacant')),
                  Expanded(
                    child: _Metric(
                      'Occupancy Rate',
                      '${(rate * 100).round()}%',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: rate,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  color: AppColors.paid,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tenants', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Metric('Total Tenants', '${tenants.length}'),
                  ),
                  Expanded(
                    child: _Metric(
                      'Check-in Tenants',
                      '${tenants.where((tenant) => tenant.checkIn.year == DateTime.now().year).length}',
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.notice.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('$noticeCount Notice Period'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                checkOutDates.isEmpty
                    ? 'Next Checkout: -'
                    : 'Next Checkout: ${formatDate(checkOutDates.first)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _RequestsContent extends StatelessWidget {
  const _RequestsContent({required this.requests, required this.complaints});
  final List<TenantRequest> requests;
  final List<dynamic> complaints;

  @override
  Widget build(BuildContext context) {
    int count(List<dynamic> items, Object status) =>
        items.where((item) => item.status == status).length;
    return Column(
      children: [
        _StatusCard(
          title: 'Tenant Requests',
          counts: [
            (
              'Pending',
              count(requests, TenantRequestStatus.pending),
              AppColors.due,
            ),
            (
              'In Progress',
              count(requests, TenantRequestStatus.inProgress),
              const Color(0xFF2563EB),
            ),
            (
              'Resolved',
              count(requests, TenantRequestStatus.resolved),
              AppColors.paid,
            ),
          ],
          action: 'View All Requests ->',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TenantRequestsPage()),
          ),
        ),
        const SizedBox(height: 12),
        _StatusCard(
          title: 'Tenant Complaints',
          counts: [
            ('Pending', count(complaints, ComplaintStatus.open), AppColors.due),
            (
              'In Progress',
              count(complaints, ComplaintStatus.inProgress),
              const Color(0xFF2563EB),
            ),
            (
              'Resolved',
              count(complaints, ComplaintStatus.resolved),
              AppColors.paid,
            ),
          ],
          action: 'View All Complaints ->',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ComplaintsPage()),
          ),
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.title,
    required this.counts,
    required this.action,
    required this.onAction,
  });
  final String title;
  final List<(String, int, Color)> counts;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < counts.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: counts[i].$3.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${counts[i].$2}',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(color: counts[i].$3),
                        ),
                        Text(
                          counts[i].$1,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: onAction, child: Text(action)),
          ),
        ],
      ),
    );
  }
}
