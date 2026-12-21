import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/warden/warden_store.dart';

class WardenRequestsPage extends ConsumerStatefulWidget {
  const WardenRequestsPage({super.key});

  @override
  ConsumerState<WardenRequestsPage> createState() => _WardenRequestsPageState();
}

class _WardenRequestsPageState extends ConsumerState<WardenRequestsPage> {
  LeaveRequestStatus _filter = LeaveRequestStatus.pending;

  @override
  Widget build(BuildContext context) {
    final pgId = currentWardenAssignment(ref)?.pgId;
    final requests = [
      for (final request in ref.watch(leaveRequestsProvider))
        if (request.pgId == pgId && request.status == _filter) request,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Requests', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Tenant leave and move-out requests',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: 'Pending',
                selected: _filter == LeaveRequestStatus.pending,
                onTap: () =>
                    setState(() => _filter = LeaveRequestStatus.pending),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Approved',
                selected: _filter == LeaveRequestStatus.approved,
                onTap: () =>
                    setState(() => _filter = LeaveRequestStatus.approved),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Rejected',
                selected: _filter == LeaveRequestStatus.rejected,
                onTap: () =>
                    setState(() => _filter = LeaveRequestStatus.rejected),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (requests.isEmpty)
          EmptyState(
            icon: Icons.assignment_outlined,
            title: 'No ${_filter.name} requests',
            message: 'There are no requests in this status.',
          )
        else
          for (final request in requests) ...[
            _RequestCard(request: request),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.request});

  final LeaveRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = request.status == LeaveRequestStatus.pending;
    final moveOut = request.requestedMoveOut;
    final statusColor = switch (request.status) {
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
              StatusChip(label: request.status.label, color: statusColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${request.roomNumber}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'Requested move-out: ${moveOut.day.toString().padLeft(2, '0')} '
            '${_month(moveOut.month)} ${moveOut.year}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(request.reason, style: Theme.of(context).textTheme.bodyMedium),
          if (request.remarks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              request.remarks,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          if (pending) ...[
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
    final response = await showDialog<String>(
      context: context,
      builder: (context) => _ResponseDialog(
        title: 'Approve leave request',
        label: 'Response (optional)',
        requiredResponse: false,
      ),
    );
    if (response == null) return;
    ref.read(leaveRequestsProvider.notifier).approve(request.id, response);
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final response = await showDialog<String>(
      context: context,
      builder: (context) => _ResponseDialog(
        title: 'Reject leave request',
        label: 'Reason',
        requiredResponse: true,
      ),
    );
    if (response == null) return;
    ref.read(leaveRequestsProvider.notifier).reject(request.id, response);
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      onSelected: (_) => onTap(),
      showCheckmark: false,
    );
  }
}

class _ResponseDialog extends StatefulWidget {
  const _ResponseDialog({
    required this.title,
    required this.label,
    required this.requiredResponse,
  });

  final String title;
  final String label;
  final bool requiredResponse;

  @override
  State<_ResponseDialog> createState() => _ResponseDialogState();
}

class _ResponseDialogState extends State<_ResponseDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        decoration: InputDecoration(labelText: widget.label),
        maxLines: 3,
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: widget.requiredResponse && _controller.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(
            widget.title.startsWith('Approve') ? 'Approve' : 'Reject',
          ),
        ),
      ],
    );
  }
}

String _month(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[month - 1];
}
