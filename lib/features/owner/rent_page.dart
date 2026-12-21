import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/section_header.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pay_later_request.dart';
import 'package:pgpulse/data/models/rent_row.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/eb_calculator_page.dart';
import 'package:pgpulse/features/owner/reminder_sheet.dart';

enum _RentFilter { all, paid, pending, overdue }

extension on _RentFilter {
  String get label => switch (this) {
    _RentFilter.all => 'All',
    _RentFilter.paid => 'Paid',
    _RentFilter.pending => 'Pending',
    _RentFilter.overdue => 'Overdue',
  };
}

class RentPage extends ConsumerStatefulWidget {
  const RentPage({super.key});

  @override
  ConsumerState<RentPage> createState() => _RentPageState();
}

class _RentPageState extends ConsumerState<RentPage> {
  _RentFilter _filter = _RentFilter.all;

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(rentRowsProvider);
    final month = ref.watch(rentLedgerProvider).month;
    final requests = [...ref.watch(payLaterProvider)]
      ..sort((a, b) {
        final rankA = a.status == PayLaterStatus.pending ? 0 : 1;
        final rankB = b.status == PayLaterStatus.pending ? 0 : 1;
        final byStatus = rankA.compareTo(rankB);
        if (byStatus != 0) {
          return byStatus;
        }
        return b.requestedOn.compareTo(a.requestedOn);
      });
    final collected = rows
        .where((row) => row.status == RentCollectionStatus.paid)
        .fold<int>(0, (sum, row) => sum + row.amount);
    final pending = rows
        .where((row) => row.status != RentCollectionStatus.paid)
        .fold<int>(0, (sum, row) => sum + row.amount);
    final visible = [
      for (final row in rows)
        if (_matches(row)) row,
    ];
    final pendingIds = [
      for (final row in rows)
        if (row.status != RentCollectionStatus.paid) row.tenant.id,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SummaryCard(
          month: month,
          collected: collected,
          pending: pending,
          canSend: pendingIds.isNotEmpty,
          onPrevious: () =>
              ref.read(rentLedgerProvider.notifier).shiftMonth(-1),
          onNext: () => ref.read(rentLedgerProvider.notifier).shiftMonth(1),
          onSendAll: () => _sendAll(pendingIds),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const EbCalculatorPage()),
            );
          },
          icon: const Icon(Icons.bolt_outlined),
          label: const Text('EB Split'),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final filter in _RentFilter.values)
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
        const SizedBox(height: 16),
        if (rows.isEmpty)
          const EmptyState(
            icon: Icons.payments_outlined,
            title: 'No tenants to collect from',
            message: 'Occupied beds will appear here with their rent and EB.',
          )
        else if (visible.isEmpty)
          EmptyState(
            icon: Icons.filter_alt_outlined,
            title: 'Nothing in ${_filter.label}',
            message: _filter == _RentFilter.paid
                ? 'No one is marked paid for this month.'
                : 'No pending rent for this month.',
          )
        else
          for (final row in visible) ...[
            _RentCard(
              row: row,
              onMarkPaid: () => _markPaid(row),
              onRemind: () => showReminderSheet(context, row.tenant.id),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 12),
        const SectionHeader(title: 'Pay later'),
        const SizedBox(height: 12),
        if (requests.isEmpty)
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'No pay later requests',
            message: 'When a tenant asks for more time, it will show here.',
          )
        else
          for (final request in requests) ...[
            _PayLaterCard(
              request: request,
              onApprove: () => _approve(request),
              onReject: () => _reject(request),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  bool _matches(RentRow row) {
    return switch (_filter) {
      _RentFilter.all => true,
      _RentFilter.paid => row.status == RentCollectionStatus.paid,
      _RentFilter.pending => row.status != RentCollectionStatus.paid,
      _RentFilter.overdue => row.status == RentCollectionStatus.dueOn25,
    };
  }

  Future<void> _sendAll(List<String> tenantIds) async {
    final count = tenantIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Send to all pending?'),
          content: Text(
            'Go through $count ${count == 1 ? 'tenant who has' : 'tenants who have'} not paid, and open WhatsApp for each.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await showSendAllSheet(context, tenantIds);
  }

  Future<void> _markPaid(RentRow row) async {
    final method = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mark as paid',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${row.tenant.name} · ${formatInr(row.amount)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Cash'),
                onTap: () => Navigator.of(context).pop('Cash'),
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('UPI'),
                onTap: () => Navigator.of(context).pop('UPI'),
              ),
            ],
          ),
        );
      },
    );
    if (method == null || !mounted) {
      return;
    }
    ref
        .read(rentLedgerProvider.notifier)
        .markPaid(tenantId: row.tenant.id, bedId: row.bed.id, method: method);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${row.tenant.name} marked paid · $method')),
    );
  }

  void _approve(PayLaterRequest request) {
    final ok = ref.read(payLaterProvider.notifier).approve(request.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${request.tenantName}\'s bed is now due on the 25th.'
              : 'That bed is vacant, so the request cannot be approved.',
        ),
      ),
    );
  }

  Future<void> _reject(PayLaterRequest request) async {
    final ok = ref.read(payLaterProvider.notifier).reject(request.id);
    if (!ok || !mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Request rejected'),
          content: Text('${request.tenantName} must pay or vacate.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.month,
    required this.collected,
    required this.pending,
    required this.canSend,
    required this.onPrevious,
    required this.onNext,
    required this.onSendAll,
  });

  final DateTime month;
  final int collected;
  final int pending;
  final bool canSend;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onSendAll;

  @override
  Widget build(BuildContext context) {
    final total = collected + pending;
    final progress = total == 0 ? 0.0 : collected / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
      decoration: AppDecorations.card,
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  formatMonth(month),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _AmountBlock(
                        label: 'Collected',
                        value: formatInr(collected),
                        color: AppColors.paid,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AmountBlock(
                        label: 'Pending',
                        value: formatInr(pending),
                        color: AppColors.due,
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: AppColors.due.withValues(alpha: 0.18),
                    color: AppColors.paid,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  total == 0
                      ? 'No rent this month'
                      : '${(progress * 100).round()}% collected',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: canSend ? onSendAll : null,
                    child: const Text('Send to all pending'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountBlock extends StatelessWidget {
  const _AmountBlock({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _RentCard extends StatelessWidget {
  const _RentCard({
    required this.row,
    required this.onMarkPaid,
    required this.onRemind,
  });

  final RentRow row;
  final VoidCallback onMarkPaid;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    final paid = row.status == RentCollectionStatus.paid;
    final color = switch (row.status) {
      RentCollectionStatus.paid => AppColors.paid,
      RentCollectionStatus.pending => const Color(0xFFB45309),
      RentCollectionStatus.dueOn25 => AppColors.due,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.tenant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Room ${row.room.number} · Bed ${row.bed.code}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(label: row.status.label, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatInr(row.amount),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (row.method != null)
            Text(
              'Paid via ${row.method}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (!paid) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onMarkPaid,
              child: const Text('Mark as paid'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onRemind,
              icon: const Icon(Icons.notifications_active_outlined, size: 18),
              label: const Text('Remind'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PayLaterCard extends StatelessWidget {
  const _PayLaterCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final PayLaterRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final pending = request.status == PayLaterStatus.pending;
    final color = switch (request.status) {
      PayLaterStatus.pending => const Color(0xFFB45309),
      PayLaterStatus.approved => AppColors.paid,
      PayLaterStatus.rejected => AppColors.vacant,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${request.tenantName} ${request.reason}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (!pending) ...[
                const SizedBox(width: 8),
                StatusChip(label: request.status.label, color: color),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatInr(request.amount),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: onApprove,
                    child: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    child: const Text('Reject'),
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
