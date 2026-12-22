import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/tenant_request.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class TenantRequestsPage extends ConsumerWidget {
  const TenantRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pgIds = ref.watch(currentOwnerPgsProvider).map((pg) => pg.id).toSet();
    final requests =
        ref
            .watch(tenantRequestsProvider)
            .where((request) => pgIds.contains(request.pgId))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Tenant Requests')),
      body: requests.isEmpty
          ? const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No tenant requests',
              message: 'Requests submitted from My Stay will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _TenantRequestCard(
                request: requests[index],
                onStatusChanged: (status) => ref
                    .read(tenantRequestsProvider.notifier)
                    .setStatus(requests[index].id, status),
              ),
            ),
    );
  }
}

class _TenantRequestCard extends StatelessWidget {
  const _TenantRequestCard({
    required this.request,
    required this.onStatusChanged,
  });

  final TenantRequest request;
  final ValueChanged<TenantRequestStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final color = switch (request.status) {
      TenantRequestStatus.pending => AppColors.due,
      TenantRequestStatus.inProgress => const Color(0xFF2563EB),
      TenantRequestStatus.resolved => AppColors.paid,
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
                  request.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(label: request.status.label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${request.tenantName} · Room ${request.roomNumber}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(request.detail),
          const SizedBox(height: 4),
          Text(
            formatDate(request.createdAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (request.ownerResponse?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              'Response: ${request.ownerResponse}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: PopupMenuButton<TenantRequestStatus>(
              tooltip: 'Update request status',
              onSelected: onStatusChanged,
              itemBuilder: (context) => [
                for (final status in TenantRequestStatus.values)
                  PopupMenuItem(value: status, child: Text(status.label)),
              ],
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 6),
                    Text('Update status'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
