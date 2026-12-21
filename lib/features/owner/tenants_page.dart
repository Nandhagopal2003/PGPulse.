import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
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
    final pg = ref.watch(currentOwnerPgProvider);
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
    final leaveRequests = [
      for (final request in ref.watch(leaveRequestsProvider))
        if (request.pgId == pg.id) request,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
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
            for (final filter in const [
              _StayFilter.all,
              _StayFilter.active,
              _StayFilter.notice,
            ])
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
        if (leaveRequests.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Leave requests', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final request in leaveRequests) ...[
            _LeaveRequestCard(
              request: request,
              onApprove: request.status == LeaveRequestStatus.pending
                  ? () => _approveLeaveRequest(context, ref, request)
                  : null,
              onReject: request.status == LeaveRequestStatus.pending
                  ? () => _rejectLeaveRequest(context, ref, request)
                  : null,
              onComplete: request.status == LeaveRequestStatus.approved
                  ? () => _completeLeaveRequest(context, ref, request)
                  : null,
            ),
            const SizedBox(height: 12),
          ],
        ],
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

  Future<void> _approveLeaveRequest(
    BuildContext context,
    WidgetRef ref,
    LeaveRequest request,
  ) async {
    final response = await _ownerResponse(
      context,
      title: 'Approve leave request?',
      label: 'Response to tenant',
      requiredResponse: false,
    );
    if (response == null) return;
    final approved = ref
        .read(leaveRequestsProvider.notifier)
        .approve(request.id, response);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approved
                ? 'Leave request approved. Confirm move-out when it happens.'
                : 'This request can no longer be approved.',
          ),
        ),
      );
    }
  }

  Future<void> _rejectLeaveRequest(
    BuildContext context,
    WidgetRef ref,
    LeaveRequest request,
  ) async {
    final response = await _ownerResponse(
      context,
      title: 'Reject leave request?',
      label: 'Reason for rejection',
      requiredResponse: true,
    );
    if (response == null) return;
    final rejected = ref
        .read(leaveRequestsProvider.notifier)
        .reject(request.id, response);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rejected
                ? 'Leave request rejected.'
                : 'Enter a reason and try again.',
          ),
        ),
      );
    }
  }

  Future<void> _completeLeaveRequest(
    BuildContext context,
    WidgetRef ref,
    LeaveRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm move-out?'),
        content: Text(
          'This marks ${request.tenantName} as moved out and makes bed ${request.bedId} vacant.',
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
    if (confirmed != true) return;
    final completed = ref
        .read(leaveRequestsProvider.notifier)
        .complete(request.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            completed
                ? 'Move-out completed and bed made vacant.'
                : 'This request is no longer ready to complete.',
          ),
        ),
      );
    }
  }

  Future<String?> _ownerResponse(
    BuildContext context, {
    required String title,
    required String label,
    required bool requiredResponse,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _OwnerResponseDialog(
        title: title,
        label: label,
        requiredResponse: requiredResponse,
      ),
    );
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

class _OwnerResponseDialog extends StatefulWidget {
  const _OwnerResponseDialog({
    required this.title,
    required this.label,
    required this.requiredResponse,
  });

  final String title;
  final String label;
  final bool requiredResponse;

  @override
  State<_OwnerResponseDialog> createState() => _OwnerResponseDialogState();
}

class _OwnerResponseDialogState extends State<_OwnerResponseDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final response = _controller.text.trim();
    if (widget.requiredResponse && response.isEmpty) {
      setState(() => _error = 'Enter a response.');
      return;
    }
    Navigator.of(context).pop(response);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(labelText: widget.label, errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Submit')),
      ],
    );
  }
}

class _LeaveRequestCard extends StatelessWidget {
  const _LeaveRequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
    required this.onComplete,
  });

  final LeaveRequest request;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final color = switch (request.status) {
      LeaveRequestStatus.pending => AppColors.notice,
      LeaveRequestStatus.approved => AppColors.paid,
      LeaveRequestStatus.rejected => AppColors.vacant,
      LeaveRequestStatus.cancelled => AppColors.textMuted,
      LeaveRequestStatus.completed => AppColors.primary,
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
                  request.tenantName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(label: request.status.label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${request.roomNumber} · Bed ${request.bedId}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text('Move-out: ${formatDate(request.requestedMoveOut)}'),
          Text('Reason: ${request.reason}'),
          if (request.remarks.isNotEmpty) Text(request.remarks),
          if (request.ownerResponse != null &&
              request.ownerResponse!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Response: ${request.ownerResponse}'),
          ],
          if (onApprove != null || onReject != null || onComplete != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onApprove != null)
                  Expanded(
                    child: FilledButton(
                      onPressed: onApprove,
                      child: const Text('Approve'),
                    ),
                  ),
                if (onApprove != null && onReject != null)
                  const SizedBox(width: 8),
                if (onReject != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                if (onComplete != null)
                  Expanded(
                    child: FilledButton(
                      onPressed: onComplete,
                      child: const Text('Confirm move-out'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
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
