import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/complaint_access.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/screens/my_stay/active_stay_card.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final stay = findActiveStay(ref.watch(bookingsProvider), user?.phone);
    final complaints = complaintsForRole(
      complaints: ref.watch(complaintsProvider),
      role: user?.role,
      tenantId: user?.phone,
      pgId: stay?.pgId,
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final leaveRequests = [
      for (final request in ref.watch(leaveRequestsProvider))
        if (request.bookingId == stay?.id) request,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: stay == null && complaints.isEmpty && leaveRequests.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'No notifications',
              message: 'Stay, complaint and leave updates will show here.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (stay != null)
                  _NotificationCard(
                    icon: Icons.home_work_outlined,
                    title: 'Active stay',
                    message:
                        '${stay.pgName} · ${stay.sharing.cardLabel} · ${stay.status.label}',
                  ),
                for (final complaint in complaints)
                  _NotificationCard(
                    icon: Icons.report_outlined,
                    title: complaint.title,
                    message: complaint.status.label,
                    status: complaint.status.label,
                    statusColor: switch (complaint.status) {
                      ComplaintStatus.open => AppColors.due,
                      ComplaintStatus.inProgress => const Color(0xFFB45309),
                      ComplaintStatus.resolved => AppColors.paid,
                    },
                  ),
                for (final request in leaveRequests)
                  _NotificationCard(
                    icon: Icons.logout,
                    title: 'Leave request',
                    message: '${request.status.label} · ${request.reason}',
                    status: request.status.label,
                    statusColor: switch (request.status) {
                      LeaveRequestStatus.pending => AppColors.notice,
                      LeaveRequestStatus.approved => AppColors.paid,
                      LeaveRequestStatus.rejected => AppColors.vacant,
                      LeaveRequestStatus.cancelled => AppColors.textMuted,
                      LeaveRequestStatus.completed => AppColors.primary,
                    },
                  ),
              ],
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.icon,
    required this.title,
    required this.message,
    this.status,
    this.statusColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? status;
  final Color? statusColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(message),
                  if (status != null && statusColor != null) ...[
                    const SizedBox(height: 8),
                    StatusChip(label: status!, color: statusColor!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
