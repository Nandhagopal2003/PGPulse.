import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/core/widgets/local_image.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class AdminApprovalsPage extends ConsumerStatefulWidget {
  const AdminApprovalsPage({super.key});

  @override
  ConsumerState<AdminApprovalsPage> createState() => _AdminApprovalsPageState();
}

class _AdminApprovalsPageState extends ConsumerState<AdminApprovalsPage> {
  OwnerApplicationStatus _filter = OwnerApplicationStatus.pending;

  @override
  Widget build(BuildContext context) {
    final applications = [
      for (final application in ref.watch(ownerApplicationsProvider))
        if (application.status == _filter) application,
    ]..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Owner Approvals',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final status in const [
                OwnerApplicationStatus.pending,
                OwnerApplicationStatus.approved,
                OwnerApplicationStatus.rejected,
              ]) ...[
                ChoiceChip(
                  label: Text(_statusLabel(status)),
                  selected: _filter == status,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = status),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (applications.isEmpty)
          EmptyState(
            icon: Icons.verified_outlined,
            title: 'No ${_statusLabel(_filter).toLowerCase()} applications',
            message: 'Owner applications with this status will appear here.',
          )
        else
          for (final application in applications) ...[
            _ApplicationCard(application: application),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ApplicationCard extends ConsumerWidget {
  const _ApplicationCard({required this.application});

  final OwnerApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = switch (application.status) {
      OwnerApplicationStatus.pending => AppColors.notice,
      OwnerApplicationStatus.approved => AppColors.paid,
      OwnerApplicationStatus.rejected => AppColors.vacant,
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
                  application.businessName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(
                label: _statusLabel(application.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            application.ownerName,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            application.address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            application.mobile,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(
                label: '${application.photoPaths.length} photo(s)',
                color: application.photoPaths.isEmpty
                    ? AppColors.notice
                    : AppColors.paid,
              ),
              StatusChip(
                label: '${application.documentPaths.length} document(s)',
                color: application.documentPaths.isEmpty
                    ? AppColors.notice
                    : AppColors.paid,
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _viewDetails(context),
            child: const Text('View Details'),
          ),
          if (application.status == OwnerApplicationStatus.pending) ...[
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve owner application?'),
        content: Text(
          'Approve ${application.ownerName} for ${application.businessName}? '
          'This will activate the owner account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final reviewed = ref
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    if (!reviewed) return;
    final approved = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.id == application.id)
        .firstOrNull;
    if (approved == null || !context.mounted) return;
    try {
      await ref.read(authProvider.notifier).activateApprovedOwner(approved);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Owner account activated.')),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject owner application?'),
        content: Text(
          'Reject ${application.ownerName} for ${application.businessName}? '
          'A reason is required.',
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
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        var value = '';
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Reject owner application'),
            content: TextField(
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason'),
              onChanged: (text) {
                value = text;
                setState(() {});
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: value.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(value.trim()),
                child: const Text('Reject'),
              ),
            ],
          ),
        );
      },
    );
    if (reason != null) {
      ref
          .read(ownerApplicationsProvider.notifier)
          .review(
            application.id,
            OwnerApplicationStatus.rejected,
            note: reason,
          );
    }
  }
}

String _statusLabel(OwnerApplicationStatus status) => switch (status) {
  OwnerApplicationStatus.pending => 'Pending',
  OwnerApplicationStatus.approved => 'Approved',
  OwnerApplicationStatus.rejected => 'Rejected',
};

extension _ApplicationDetailsNavigation on _ApplicationCard {
  void _viewDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _OwnerApplicationDetailsPage(application: application),
      ),
    );
  }
}

class _OwnerApplicationDetailsPage extends ConsumerWidget {
  const _OwnerApplicationDetailsPage({required this.application});

  final OwnerApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = switch (application.status) {
      OwnerApplicationStatus.pending => AppColors.notice,
      OwnerApplicationStatus.approved => AppColors.paid,
      OwnerApplicationStatus.rejected => AppColors.vacant,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Details'),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        application.businessName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    StatusChip(
                      label: _statusLabel(application.status),
                      color: statusColor,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailRow(
                  icon: Icons.person_outline,
                  label: 'Owner',
                  value: application.ownerName,
                ),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: application.address,
                ),
                _DetailRow(
                  icon: Icons.phone_outlined,
                  label: 'Contact',
                  value: application.mobile,
                ),
                _DetailRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: application.email,
                ),
                _DetailRow(
                  icon: Icons.apartment_outlined,
                  label: 'Building count',
                  value: '${application.buildingCount}',
                ),
                _DetailRow(
                  icon: Icons.verified_outlined,
                  label: 'Verification',
                  value: application.verificationDetails,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Documents', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (application.documentPaths.isEmpty &&
              application.photoPaths.isEmpty)
            const EmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No documents submitted',
              message: 'The applicant has not added files to this application.',
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppDecorations.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${application.documentPaths.length} document(s)',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (application.photoPaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Photos',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final path in application.photoPaths)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: localImage(path, width: 132, height: 96),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          if (application.reviewNote?.isNotEmpty == true) ...[
            const SizedBox(height: 16),
            Text('Review note', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: AppDecorations.card,
              child: Text(application.reviewNote!),
            ),
          ],
          if (application.status == OwnerApplicationStatus.pending) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _rejectFromDetails(context, ref),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _approveFromDetails(context, ref),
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

  Future<void> _approveFromDetails(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Approve owner application?'),
        content: Text(
          'Approve ${application.ownerName} for ${application.businessName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final reviewed = ref
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    if (!reviewed) return;
    final approved = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.id == application.id)
        .firstOrNull;
    if (approved == null) return;
    try {
      await ref.read(authProvider.notifier).activateApprovedOwner(approved);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Owner account activated.')),
        );
        Navigator.of(context).pop();
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _rejectFromDetails(BuildContext context, WidgetRef ref) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        var value = '';
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Reject owner application'),
            content: TextField(
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason'),
              onChanged: (text) {
                value = text;
                setState(() {});
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: value.trim().isEmpty
                    ? null
                    : () => Navigator.of(context).pop(value.trim()),
                child: const Text('Reject'),
              ),
            ],
          ),
        );
      },
    );
    if (reason == null || !context.mounted) return;
    ref
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.rejected, note: reason);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Application rejected.')));
    Navigator.of(context).pop();
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
