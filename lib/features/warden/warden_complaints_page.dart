import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/complaint_access.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_style.dart';
import 'package:url_launcher/url_launcher.dart';

class WardenComplaintsPage extends ConsumerStatefulWidget {
  const WardenComplaintsPage({super.key});

  @override
  ConsumerState<WardenComplaintsPage> createState() =>
      _WardenComplaintsPageState();
}

class _WardenComplaintsPageState extends ConsumerState<WardenComplaintsPage> {
  ComplaintStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final assignment = currentWardenAssignment(ref);
    final complaints = [
      for (final complaint in complaintsForRole(
        complaints: ref.watch(complaintsProvider),
        role: user?.role,
        pgId: assignment?.pgId,
        wardenId: assignment?.id,
      ))
        if (_filter == null || complaint.status == _filter) complaint,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final tenants = ref.watch(tenantsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Complaints', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == null,
                showCheckmark: false,
                onSelected: (_) => setState(() => _filter = null),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Open'),
                selected: _filter == ComplaintStatus.open,
                showCheckmark: false,
                onSelected: (_) =>
                    setState(() => _filter = ComplaintStatus.open),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('In Progress'),
                selected: _filter == ComplaintStatus.inProgress,
                showCheckmark: false,
                onSelected: (_) =>
                    setState(() => _filter = ComplaintStatus.inProgress),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Resolved'),
                selected: _filter == ComplaintStatus.resolved,
                showCheckmark: false,
                onSelected: (_) =>
                    setState(() => _filter = ComplaintStatus.resolved),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (complaints.isEmpty)
          const EmptyState(
            icon: Icons.report_outlined,
            title: 'No complaints',
            message: 'Tenant issues will show here.',
          )
        else
          for (final complaint in complaints) ...[
            _Card(
              complaint: complaint,
              phone: tenants
                  .where(
                    (tenant) =>
                        tenant.id == complaint.tenantId ||
                        tenant.phone == complaint.tenantId,
                  )
                  .firstOrNull
                  ?.phone,
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.complaint, required this.phone});

  final Complaint complaint;
  final String? phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = switch (complaint.status) {
      ComplaintStatus.open => AppColors.due,
      ComplaintStatus.inProgress => const Color(0xFFB45309),
      ComplaintStatus.resolved => AppColors.paid,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            complaint.tenantName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${complaint.roomNumber}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(complaint.title, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 8),
          Text(complaint.detail, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          Text(complaint.category.label, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          StatusChip(label: complaint.status.label, color: color),
          const SizedBox(height: 12),
          WardenButton(
            english: 'In progress',
            tamil: 'நடப்பில்',
            filled: false,
            onPressed: complaint.status == ComplaintStatus.inProgress
                ? null
                : () => ref
                      .read(complaintsProvider.notifier)
                      .setStatus(complaint.id, ComplaintStatus.inProgress),
          ),
          const SizedBox(height: 8),
          WardenButton(
            english: 'Resolved',
            tamil: 'முடிந்தது',
            onPressed: complaint.status == ComplaintStatus.resolved
                ? null
                : () => ref
                      .read(complaintsProvider.notifier)
                      .setStatus(complaint.id, ComplaintStatus.resolved),
          ),
          const SizedBox(height: 8),
          WardenButton(
            english: 'Add response',
            tamil: 'பதில்',
            filled: false,
            onPressed: () => _respond(context, ref),
          ),
          const SizedBox(height: 8),
          WardenButton(
            english: 'Call tenant',
            tamil: 'அழைக்க',
            icon: Icons.call,
            filled: false,
            onPressed: phone == null ? null : () => _call(context, phone!),
          ),
        ],
      ),
    );
  }

  Future<void> _respond(BuildContext context, WidgetRef ref) async {
    final response = await showDialog<String>(
      context: context,
      builder: (_) => _ComplaintResponseDialog(initial: complaint.response),
    );
    if (response == null || !context.mounted) return;
    ref
        .read(complaintsProvider.notifier)
        .respond(complaint.id, complaint.status, response);
  }

  Future<void> _call(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: '+91$phone');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        _failed(context);
      }
    } catch (_) {
      if (context.mounted) {
        _failed(context);
      }
    }
  }

  void _failed(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not start the call.')));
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
