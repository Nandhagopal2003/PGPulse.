import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/complaints_page.dart';
import 'package:pgpulse/features/owner/tenant_detail_page.dart';

enum _StayFilter { all, active, notice, left }

extension on _StayFilter {
  String get label => switch (this) {
    _StayFilter.all => 'All',
    _StayFilter.active => 'Active',
    _StayFilter.notice => 'Notice period',
    _StayFilter.left => 'Left',
  };
}

class TenantsPage extends ConsumerStatefulWidget {
  const TenantsPage({super.key});

  @override
  ConsumerState<TenantsPage> createState() => _TenantsPageState();
}

class _TenantsPageState extends ConsumerState<TenantsPage> {
  final _search = TextEditingController();
  _StayFilter _filter = _StayFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final pg = ref.watch(ownerPgProvider);
    final roomsForPg = [
      for (final room in ref.watch(roomsProvider))
        if (room.pgId == pg.id) room,
    ];
    final roomIds = roomsForPg.map((room) => room.id).toSet();
    final beds = [
      for (final bed in ref.watch(ownerBedsProvider))
        if (roomIds.contains(bed.roomId)) bed,
    ];
    final rooms = {for (final room in roomsForPg) room.id: room};
    final complaints = [
      for (final complaint in ref.watch(complaintsProvider))
        if (complaint.pgId == pg.id) complaint,
    ];
    final tenants = [
      for (final tenant in ref.watch(tenantsProvider))
        if (tenant.pgId == pg.id) tenant,
    ]..sort((a, b) => a.name.compareTo(b.name));
    final notice = [
      for (final tenant in tenants)
        if (_kind(tenant, beds) == _StayFilter.notice &&
            _matches(tenant, beds, rooms, query))
          tenant,
    ];
    final visible = [
      for (final tenant in tenants)
        if (_kind(tenant, beds) == _filter || _filter == _StayFilter.all)
          if (_matches(tenant, beds, rooms, query)) tenant,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search name or room',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final filter in _StayFilter.values)
              ChoiceChip(
                label: Text(filter.label),
                selected: _filter == filter,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: _filter == filter ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _filter = filter),
              ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ComplaintsPage()),
            );
          },
          icon: const Icon(Icons.report_outlined),
          label: Text('Complaints (${complaints.length})'),
        ),
        if (notice.isNotEmpty && _filter != _StayFilter.left) ...[
          const SizedBox(height: 16),
          Text(
            'Check-out requests',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final tenant in notice) ...[
            _CheckoutCard(
              tenant: tenant,
              bed: _bed(beds, tenant),
              onYes: () =>
                  ref.read(ownerBedsProvider.notifier).markVacant(tenant.bedId),
              onStay: () => _stillStaying(tenant),
            ),
            const SizedBox(height: 12),
          ],
        ],
        const SizedBox(height: 8),
        if (visible.isEmpty)
          EmptyState(
            icon: Icons.person_search,
            title: query.isEmpty ? 'No tenants here' : 'No matches',
            message: query.isEmpty
                ? 'This filter has no one in it yet.'
                : 'Try another name or room number.',
          )
        else
          for (final tenant in visible) ...[
            _TenantCard(
              tenant: tenant,
              bed: _bed(beds, tenant),
              room: rooms[_bed(beds, tenant)?.roomId],
              kind: _kind(tenant, beds),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TenantDetailPage(tenantId: tenant.id),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  void _stillStaying(Tenant tenant) {
    final row = ref
        .read(rentRowsProvider)
        .where((item) => item.tenant.id == tenant.id)
        .firstOrNull;
    ref.read(tenantsProvider.notifier).clearCheckout(tenant.bedId);
    ref
        .read(ownerBedsProvider.notifier)
        .setStatus(tenant.bedId, BedStatus.paid);
    if (row?.method == null) {
      ref.read(rentLedgerProvider.notifier).markChargePending(tenant.id);
    }
  }

  bool _matches(
    Tenant tenant,
    List<Bed> beds,
    Map<String, Room> rooms,
    String query,
  ) {
    if (query.isEmpty) {
      return true;
    }
    final bed = _bed(beds, tenant);
    final room = rooms[bed?.roomId];
    final haystack =
        '${tenant.name} ${tenant.phone} ${room?.number ?? ''} ${tenant.bedId}'
            .toLowerCase();
    return haystack.contains(query);
  }
}

_StayFilter _kind(Tenant tenant, List<Bed> beds) {
  if (tenant.left) {
    return _StayFilter.left;
  }
  final bed = _bed(beds, tenant);
  if (bed != null &&
      bed.tenantId == tenant.id &&
      bed.status == BedStatus.notice) {
    return _StayFilter.notice;
  }
  return _StayFilter.active;
}

Bed? _bed(List<Bed> beds, Tenant tenant) {
  for (final bed in beds) {
    if (bed.id == tenant.bedId) {
      return bed;
    }
  }
  return null;
}

class _CheckoutCard extends StatelessWidget {
  const _CheckoutCard({
    required this.tenant,
    required this.bed,
    required this.onYes,
    required this.onStay,
  });

  final Tenant tenant;
  final Bed? bed;
  final VoidCallback onYes;
  final VoidCallback onStay;

  @override
  Widget build(BuildContext context) {
    final code = bed?.code ?? tenant.bedId.substring(3);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Did ${tenant.name} vacate Bed $code?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            tenant.checkOut == null
                ? 'Notice period'
                : 'Notice until ${formatDate(tenant.checkOut!)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(onPressed: onYes, child: const Text('Yes')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: onStay,
                  child: const Text('Still staying'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({
    required this.tenant,
    required this.bed,
    required this.room,
    required this.kind,
    required this.onTap,
  });

  final Tenant tenant;
  final Bed? bed;
  final Room? room;
  final _StayFilter kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chip = switch (kind) {
      _StayFilter.notice => const StatusChip(
        label: 'Notice period',
        color: AppColors.notice,
      ),
      _StayFilter.left => const StatusChip(
        label: 'Left',
        color: AppColors.textMuted,
      ),
      _ => const StatusChip(label: 'Active', color: AppColors.paid),
    };
    return Container(
      decoration: AppDecorations.card,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    tenant.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tenant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          chip,
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Room ${room?.number ?? tenant.roomNumber ?? tenant.bedId.substring(0, 3)} · Bed ${bed?.code ?? tenant.bedCode ?? tenant.bedId.substring(3)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatInr(tenant.rent),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'In ${formatDate(tenant.checkIn)}'
                        '${tenant.checkOut == null ? '' : ' · Out ${formatDate(tenant.checkOut!)}'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
