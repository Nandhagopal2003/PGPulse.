import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_style.dart';
import 'package:url_launcher/url_launcher.dart';

class WardenComplaintsPage extends ConsumerWidget {
  const WardenComplaintsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pgId = currentWardenAssignment(ref)?.pgId;
    final complaints = [
      for (final complaint in ref.watch(complaintsProvider))
        if (complaint.pgId == pgId) complaint,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final tenants = ref.watch(tenantsProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const LimitedAccessNote(),
        const SizedBox(height: 16),
        const Text(
          'Complaints',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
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
                  .where((tenant) => tenant.id == complaint.tenantId)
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.text, width: 1.4),
      ),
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
