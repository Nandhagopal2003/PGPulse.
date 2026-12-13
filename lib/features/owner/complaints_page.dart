import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/complaint_access.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class ComplaintsPage extends ConsumerWidget {
  const ComplaintsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final complaints = complaintsForRole(
      complaints: ref.watch(complaintsProvider),
      role: user?.role,
      ownerPgIds: ref.watch(currentOwnerPgsProvider).map((pg) => pg.id).toSet(),
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Complaints')),
      body: complaints.isEmpty
          ? const EmptyState(
              icon: Icons.report_outlined,
              title: 'No complaints',
              message: 'Tenant issues will show here with the room number.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: complaints.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _ComplaintCard(complaint: complaints[index]);
              },
            ),
    );
  }
}

class _ComplaintCard extends ConsumerWidget {
  const _ComplaintCard({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = switch (complaint.status) {
      ComplaintStatus.open => AppColors.due,
      ComplaintStatus.inProgress => const Color(0xFFB45309),
      ComplaintStatus.resolved => AppColors.paid,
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
                  complaint.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(label: complaint.status.label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${complaint.roomNumber} · ${complaint.tenantName}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(complaint.detail, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(
            complaint.category.label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            formatDate(complaint.createdAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _pickStatus(context, ref),
            child: const Text('Update status'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickStatus(BuildContext context, WidgetRef ref) async {
    final next = await showModalBottomSheet<ComplaintStatus>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final status in ComplaintStatus.values)
                ListTile(
                  title: Text(status.label),
                  trailing: status == complaint.status
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(status),
                ),
            ],
          ),
        );
      },
    );
    if (next == null) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    final response = await showDialog<String>(
      context: context,
      builder: (context) =>
          _ComplaintResponseDialog(initial: complaint.response),
    );
    if (response == null || !context.mounted) {
      return;
    }
    ref.read(complaintsProvider.notifier).respond(complaint.id, next, response);
  }
}

class _ComplaintResponseDialog extends StatefulWidget {
  const _ComplaintResponseDialog({required this.initial});

  final String? initial;

  @override
  State<_ComplaintResponseDialog> createState() =>
      _ComplaintResponseDialogState();
}

class _ComplaintResponseDialogState extends State<_ComplaintResponseDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Response to tenant'),
      content: TextField(
        controller: _controller,
        minLines: 3,
        maxLines: 5,
        decoration: const InputDecoration(labelText: 'Response (optional)'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
