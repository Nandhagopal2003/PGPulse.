import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/reminder_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class TenantDetailPage extends ConsumerWidget {
  const TenantDetailPage({super.key, required this.tenantId});

  final String tenantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenant = ref
        .watch(tenantsProvider)
        .where((item) => item.id == tenantId)
        .firstOrNull;
    if (tenant == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Tenant not found',
          message: 'This stay is no longer on the list.',
        ),
      );
    }
    final roomNumber = tenant.bedId.substring(0, 3);
    final bedCode = tenant.bedId.substring(3);
    final complaints = [
      for (final complaint in ref.watch(complaintsProvider))
        if (complaint.tenantId == tenant.id) complaint,
    ];
    final rentRow = ref
        .watch(rentRowsProvider)
        .where((row) => row.tenant.id == tenant.id)
        .firstOrNull;
    final history = _history(
      tenant,
      rentRow?.status.label ?? 'Paid',
      rentRow?.amount,
    );

    return Scaffold(
      appBar: AppBar(title: Text(tenant.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  tenant.name.characters.first.toUpperCase(),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tenant.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      'Room $roomNumber · Bed $bedCode',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '+91 ${formatPhone(tenant.phone)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            icon: tenant.aadhaarUploaded
                ? Icons.verified_outlined
                : Icons.error_outline,
            iconColor: tenant.aadhaarUploaded ? AppColors.paid : AppColors.due,
            title: tenant.aadhaarUploaded
                ? 'Aadhaar uploaded'
                : 'Aadhaar not uploaded',
            subtitle: 'ID verification is stored on this phone.',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.contact_phone_outlined,
            iconColor: AppColors.primary,
            title: tenant.emergencyName,
            subtitle: '+91 ${formatPhone(tenant.emergencyPhone)}',
          ),
          const SizedBox(height: 16),
          Text(
            'Payment history',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No payments yet',
              message: 'History starts from the check-in month.',
            )
          else
            for (final item in history)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: AppDecorations.card,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatMonth(item.month),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            formatInr(item.amount),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(
                      label: item.label,
                      color: item.label == 'Paid'
                          ? AppColors.paid
                          : item.label == 'Due on 25th'
                          ? AppColors.due
                          : const Color(0xFFB45309),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 8),
          Text('Complaints', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (complaints.isEmpty)
            const EmptyState(
              icon: Icons.report_outlined,
              title: 'No complaints',
              message: 'This tenant has not raised anything.',
            )
          else
            for (final complaint in complaints) ...[
              _ComplaintLine(complaint: complaint),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _call(context, tenant.phone),
            icon: const Icon(Icons.call),
            label: const Text('Call'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => openRentReminder(
              context,
              phone: tenant.phone,
              message:
                  'Hello ${tenant.name}, this is Ramesh from Sri Balaji Men\'s PG.',
            ),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('WhatsApp'),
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
        _toast(context, 'Could not start a call.');
      }
    } catch (_) {
      if (context.mounted) {
        _toast(context, 'Could not start a call.');
      }
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

List<({DateTime month, String label, int amount})> _history(
  Tenant tenant,
  String currentLabel,
  int? currentAmount,
) {
  final rows = <({DateTime month, String label, int amount})>[];
  final checkIn = tenant.checkIn;
  final rent = tenant.rent;
  final amount = currentAmount ?? rent;
  for (var i = 0; i < 3; i++) {
    final month = DateTime(2026, 11 - i);
    final started =
        month.year > checkIn.year ||
        (month.year == checkIn.year && month.month >= checkIn.month);
    if (!started) {
      continue;
    }
    rows.add((
      month: month,
      label: i == 0 ? currentLabel : 'Paid',
      amount: i == 0 ? amount : rent,
    ));
  }
  return rows;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintLine extends StatelessWidget {
  const _ComplaintLine({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context) {
    final color = switch (complaint.status) {
      ComplaintStatus.open => AppColors.due,
      ComplaintStatus.inProgress => const Color(0xFFB45309),
      ComplaintStatus.resolved => AppColors.paid,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Row(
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
    );
  }
}
