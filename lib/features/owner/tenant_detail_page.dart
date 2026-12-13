import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/complaint_access.dart';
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
    final bed = ref
        .watch(ownerBedsProvider)
        .where((item) => item.id == tenant.bedId)
        .firstOrNull;
    final room = ref
        .watch(roomsProvider)
        .where((item) => item.id == bed?.roomId)
        .firstOrNull;
    final roomNumber =
        room?.number ?? tenant.roomNumber ?? tenant.bedId.substring(0, 3);
    final bedCode = bed?.code ?? tenant.bedCode ?? tenant.bedId.substring(3);
    final complaints = complaintsForOwnerTenant(
      complaints: ref.watch(complaintsProvider),
      tenantId: tenant.id,
      tenantPhone: tenant.phone,
      pgId: tenant.pgId,
    );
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
      appBar: AppBar(
        title: Text(tenant.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Tenant actions',
            onSelected: (action) {
              if (action == 'edit') {
                _editTenant(context, ref, tenant);
              } else {
                _markMovedOut(context, ref, tenant);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit details')),
              if (!tenant.left)
                const PopupMenuItem(
                  value: 'move_out',
                  child: Text('Mark moved out'),
                ),
            ],
          ),
        ],
      ),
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

  Future<void> _editTenant(
    BuildContext context,
    WidgetRef ref,
    Tenant tenant,
  ) async {
    final updated = await showDialog<Tenant>(
      context: context,
      builder: (context) => _EditTenantDialog(tenant: tenant),
    );
    if (updated == null) {
      return;
    }
    ref.read(tenantsProvider.notifier).upsert(updated);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${updated.name} updated.')));
    }
  }

  Future<void> _markMovedOut(
    BuildContext context,
    WidgetRef ref,
    Tenant tenant,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mark ${tenant.name} moved out?'),
        content: const Text(
          'The bed will become vacant and the tenant record will stay in history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    ref.read(ownerBedsProvider.notifier).markVacant(tenant.bedId);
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

class _EditTenantDialog extends StatefulWidget {
  const _EditTenantDialog({required this.tenant});

  final Tenant tenant;

  @override
  State<_EditTenantDialog> createState() => _EditTenantDialogState();
}

class _EditTenantDialogState extends State<_EditTenantDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _rent;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.tenant.name);
    _phone = TextEditingController(text: widget.tenant.phone);
    _rent = TextEditingController(text: widget.tenant.rent.toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _rent.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final rent = int.tryParse(_rent.text.trim());
    if (name.length < 2) {
      setState(() => _error = 'Enter the tenant name.');
    } else if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
    } else if (rent == null || rent <= 0) {
      setState(() => _error = 'Enter a valid monthly rent.');
    } else {
      Navigator.of(
        context,
      ).pop(widget.tenant.copyWith(name: name, phone: phone, rent: rent));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit tenant'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Phone',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rent,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly rent',
                prefixText: '₹ ',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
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
