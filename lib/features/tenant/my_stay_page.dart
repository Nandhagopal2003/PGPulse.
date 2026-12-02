import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class MyStayPage extends ConsumerWidget {
  const MyStayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider)?.phone;
    final stays = [
      for (final booking in ref.watch(bookingsProvider))
        if (booking.phone == phone && booking.status == BookingStatus.confirmed)
          booking,
    ];
    final allComplaints = ref.watch(complaintsProvider);

    if (stays.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.home_work_outlined,
          title: 'My Stay',
          message: 'Your bed, rent and complaints will show here.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: stays.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final stay = stays[index];
        final complaints = [
          for (final complaint in allComplaints)
            if (complaint.tenantId == stay.id) complaint,
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final dates = stay.checkOut == null
            ? 'Move in ${formatDate(stay.moveIn)}'
            : '${formatDate(stay.moveIn)} – ${formatDate(stay.checkOut!)}';
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stay.pgName, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                stay.bedCode == null
                    ? stay.sharing.cardLabel
                    : 'Bed ${stay.bedCode} · ${stay.sharing.cardLabel}',
              ),
              Text(dates),
              Text('${formatInr(stay.rent)} rent'),
              if (stay.id.startsWith('PGP-'))
                Text(
                  stay.id,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _raiseComplaint(context, ref, stay),
                icon: const Icon(Icons.report_outlined),
                label: const Text('Report an issue'),
              ),
              if (complaints.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'My complaints',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                for (final complaint in complaints) ...[
                  _ComplaintSummary(complaint: complaint),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _raiseComplaint(
    BuildContext context,
    WidgetRef ref,
    Booking stay,
  ) async {
    final draft = await showDialog<_ComplaintDraft>(
      context: context,
      builder: (context) => const _ComplaintForm(),
    );
    if (draft == null || !context.mounted) {
      return;
    }
    ref
        .read(complaintsProvider.notifier)
        .raise(
          pgId: stay.pgId,
          tenantId: stay.id,
          tenantName: stay.guestName,
          roomNumber: stay.bedCode ?? 'Not assigned',
          title: draft.title,
          detail: draft.detail,
        );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Complaint submitted.')));
  }
}

class _ComplaintSummary extends StatelessWidget {
  const _ComplaintSummary({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context) {
    final color = switch (complaint.status) {
      ComplaintStatus.open => AppColors.due,
      ComplaintStatus.inProgress => const Color(0xFFB45309),
      ComplaintStatus.resolved => AppColors.paid,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(complaint.title)),
              StatusChip(label: complaint.status.label, color: color),
            ],
          ),
          if (complaint.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(complaint.detail),
          ],
        ],
      ),
    );
  }
}

class _ComplaintDraft {
  const _ComplaintDraft({required this.title, required this.detail});

  final String title;
  final String detail;
}

class _ComplaintForm extends StatefulWidget {
  const _ComplaintForm();

  @override
  State<_ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<_ComplaintForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _detail = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report an issue'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Issue'),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a short issue title.'
                  : null,
            ),
            TextFormField(
              controller: _detail,
              decoration: const InputDecoration(labelText: 'Details'),
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 4,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Describe the issue.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) {
              return;
            }
            Navigator.of(context).pop(
              _ComplaintDraft(
                title: _title.text.trim(),
                detail: _detail.text.trim(),
              ),
            );
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
