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
import 'package:pgpulse/screens/my_stay/active_stay_card.dart';
import 'package:url_launcher/url_launcher.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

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
    final ownerPhone = stay == null
        ? null
        : ref
              .watch(listingsProvider)
              .where((pg) => pg.id == stay.pgId)
              .firstOrNull
              ?.ownerPhone;
    return Scaffold(
      appBar: AppBar(title: const Text('Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Support', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'Contact your PG owner or PGPulse support, or review your complaint history.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Text(
            'Contact PGPulse Support',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: const Text(
              'PGPulse support contact details have not been configured in this app.',
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Contact your stay',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          _ContactCard(
            icon: Icons.person_outline,
            title: 'PG owner',
            subtitle: ownerPhone == null
                ? 'Phone unavailable'
                : '+91 ${formatPhone(ownerPhone)}',
            enabled: ownerPhone != null,
            onCall: ownerPhone == null
                ? null
                : () => _launch(
                    context,
                    Uri(scheme: 'tel', path: '+91$ownerPhone'),
                  ),
            onWhatsApp: ownerPhone == null
                ? null
                : () => _launch(
                    context,
                    Uri.parse(
                      'https://wa.me/91$ownerPhone?text=${Uri.encodeComponent('Hello, I need help with my PG stay.')}',
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          Text('My Complaints', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (complaints.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No complaints',
              message: 'Your complaint and maintenance history will show here.',
            )
          else
            for (final complaint in complaints) ...[
              _ComplaintCard(complaint: complaint),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 20),
          Text('FAQs', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const ExpansionTile(
            title: Text('How do I request a leave?'),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  'Open My Stay, choose Leave request, enter your move-out date and reason, then submit. Your bed stays occupied until the owner confirms move-out.',
                ),
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('When is my rent due?'),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  'Check the rent details in My Stay. Rent reminders and payment status are shown from the local stay data.',
                ),
              ),
            ],
          ),
          const ExpansionTile(
            title: Text('Who should I contact for an emergency?'),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  'Call the PG owner first. For PG access or on-site issues, contact the warden.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _launch(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the external app.')),
        );
      }
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the external app.')),
        );
      }
    }
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onCall,
    required this.onWhatsApp,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onCall;
  final VoidCallback? onWhatsApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: enabled ? onCall : null,
                  child: const Text('Call'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: enabled ? onWhatsApp : null,
                  child: const Text('WhatsApp'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.complaint});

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  complaint.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(label: _statusLabel(complaint.status), color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(complaint.detail),
          const SizedBox(height: 4),
          Text(
            complaint.category.label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            formatDate(complaint.createdAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (complaint.response != null && complaint.response!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Owner response',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(complaint.response!),
          ],
        ],
      ),
    );
  }
}

String _statusLabel(ComplaintStatus status) => switch (status) {
  ComplaintStatus.open => 'Pending',
  ComplaintStatus.inProgress => 'In progress',
  ComplaintStatus.resolved => 'Resolved',
};
