import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';
import 'package:pgpulse/screens/my_stay/active_stay_card.dart';

class MyStayScreen extends ConsumerWidget {
  const MyStayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final stay = findActiveStay(ref.watch(bookingsProvider), user?.phone);
    if (stay == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EmptyState(
              icon: Icons.home_work_outlined,
              title: 'No active stay yet',
              message: 'Explore PGs and book a stay to see it here.',
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => ref.read(tenantTabProvider.notifier).select(1),
              child: const Text('Explore PGs'),
            ),
          ],
        ),
      );
    }

    final listings = ref.watch(listingsProvider);
    final area = _areaFor(listings, stay.pgId);
    final roomBed = roomAndBed(stay);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('My Stay', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        ActiveStayCard(
          stay: stay,
          area: area,
          onPayRent: () => _showTodo(context, 'Rent payment'),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: AppDecorations.card,
          child: Row(
            children: [
              Expanded(
                child: _DetailItem(label: 'Room', value: roomBed.room),
              ),
              Expanded(
                child: _DetailItem(label: 'Bed', value: roomBed.bed),
              ),
              Expanded(
                child: _DetailItem(
                  label: 'Sharing',
                  value: stay.sharing.cardLabel,
                ),
              ),
              Expanded(
                child: _DetailItem(
                  label: 'Check-in',
                  value: formatDate(stay.moveIn),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _QuickAction(
              icon: Icons.flag_outlined,
              label: 'Raise complaint',
              onTap: () => _raiseComplaint(context, ref, stay),
            ),
            _QuickAction(
              icon: Icons.phone_outlined,
              label: 'Contact owner',
              onTap: () => _showTodo(context, 'Owner contact'),
            ),
            _QuickAction(
              icon: Icons.lock_outline,
              label: 'Check-in details',
              onTap: () => _showCheckIn(context, stay),
            ),
            _QuickAction(
              icon: Icons.login_outlined,
              label: 'Leave request',
              onTap: () => _showTodo(context, 'Leave request'),
            ),
          ],
        ),
      ],
    );
  }

  String _areaFor(List<Pg> listings, String pgId) {
    for (final pg in listings) {
      if (pg.id == pgId) return pg.area;
    }
    return 'Chennai';
  }

  void _showTodo(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // TODO: Connect this action to the backend workflow.
        content: Text('$feature is not connected yet.'),
      ),
    );
  }

  void _showCheckIn(BuildContext context, Booking stay) {
    final roomBed = roomAndBed(stay);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Check-in details',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text('Room: ${roomBed.room}'),
            Text('Bed: ${roomBed.bed}'),
            Text('Sharing: ${stay.sharing.cardLabel}'),
            Text('Check-in: ${formatDate(stay.moveIn)}'),
          ],
        ),
      ),
    );
  }

  Future<void> _raiseComplaint(
    BuildContext context,
    WidgetRef ref,
    Booking stay,
  ) async {
    final draft = await showDialog<_ComplaintDraft>(
      context: context,
      builder: (_) => const _ComplaintForm(),
    );
    if (draft == null || !context.mounted) return;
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

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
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
      title: const Text('Raise complaint'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Issue'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a short issue title.'
                  : null,
            ),
            TextFormField(
              controller: _detail,
              decoration: const InputDecoration(labelText: 'Details'),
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
            if (!_form.currentState!.validate()) return;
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
