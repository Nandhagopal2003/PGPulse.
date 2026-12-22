import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/complaint_access.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/leave_request.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/tenant_request.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';
import 'package:pgpulse/screens/my_stay/active_stay_card.dart';
import 'package:url_launcher/url_launcher.dart';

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
    final leaveRequest = ref
        .watch(leaveRequestsProvider)
        .where((item) => item.bookingId == stay.id)
        .firstOrNull;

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
              icon: Icons.forum_outlined,
              label: 'Requests & Complaints',
              onTap: () => _openRequestOptions(context, ref, stay),
            ),
            _QuickAction(
              icon: Icons.security_outlined,
              label: 'Contact Warden',
              onTap: () => _contactWarden(context, ref, stay.pgId),
            ),
            _QuickAction(
              icon: Icons.lock_outline,
              label: 'Check-in details',
              onTap: () => _showCheckIn(context, stay),
            ),
            _QuickAction(
              icon: Icons.login_outlined,
              label: 'Leave request',
              onTap: () => _openLeaveRequest(context, ref, stay),
            ),
          ],
        ),
        if (leaveRequest != null) ...[
          const SizedBox(height: 20),
          _LeaveRequestStatusCard(
            request: leaveRequest,
            onCancel: leaveRequest.status == LeaveRequestStatus.pending
                ? () {
                    if (ref
                        .read(leaveRequestsProvider.notifier)
                        .cancel(leaveRequest.id)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Leave request cancelled.'),
                        ),
                      );
                    }
                  }
                : null,
          ),
        ],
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

  Future<void> _contactWarden(
    BuildContext context,
    WidgetRef ref,
    String pgId,
  ) async {
    final warden = assignedWardenForPg(ref.read(staffProvider), pgId);
    if (warden == null || warden.phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active Warden is assigned to this PG.'),
        ),
      );
      return;
    }
    final digits = warden.phone.replaceAll(RegExp(r'\D'), '');
    final localPhone = digits.startsWith('91') ? digits.substring(2) : digits;
    final internationalPhone = '91$localPhone';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.security_outlined),
                title: Text(warden.name),
                subtitle: Text('+91 ${formatPhone(localPhone)}'),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _launchContact(
                          context,
                          Uri(scheme: 'tel', path: '+$internationalPhone'),
                        );
                      },
                      icon: const Icon(Icons.call_outlined),
                      label: const Text('Call'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _launchContact(
                          context,
                          Uri.parse(
                            'https://wa.me/$internationalPhone?text=${Uri.encodeComponent('Hello, I am a tenant at your PG.')}',
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchContact(BuildContext context, Uri uri) async {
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

  Future<void> _openRequestOptions(
    BuildContext context,
    WidgetRef ref,
    Booking stay,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_comment_outlined),
              title: const Text('Raise a Request'),
              onTap: () => Navigator.of(sheetContext).pop('request'),
            ),
            ListTile(
              leading: const Icon(Icons.report_outlined),
              title: const Text('Raise a Complaint'),
              onTap: () => Navigator.of(sheetContext).pop('complaint'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'request') {
      await _raiseTenantRequest(context, ref, stay);
    } else if (action == 'complaint') {
      await _raiseComplaint(context, ref, stay);
    }
  }

  Future<void> _raiseTenantRequest(
    BuildContext context,
    WidgetRef ref,
    Booking stay,
  ) async {
    final draft = await showDialog<_TenantRequestDraft>(
      context: context,
      builder: (_) => const _TenantRequestForm(),
    );
    if (draft == null || !context.mounted) return;
    final user = ref.read(authProvider);
    final roomBed = roomAndBed(stay);
    final submitted = ref
        .read(tenantRequestsProvider.notifier)
        .submit(
          TenantRequest(
            id: 'tenant_request_${DateTime.now().microsecondsSinceEpoch}',
            pgId: stay.pgId,
            bookingId: stay.id,
            tenantId: user?.phone ?? stay.phone,
            tenantName: stay.guestName,
            tenantPhone: stay.phone,
            roomNumber: '${roomBed.room} · Bed ${roomBed.bed}',
            title: draft.title,
            detail: draft.detail,
            status: TenantRequestStatus.pending,
            createdAt: DateTime.now(),
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          submitted
              ? 'Request submitted.'
              : 'Unable to submit this request. Please try again.',
        ),
      ),
    );
  }

  Future<void> _openLeaveRequest(
    BuildContext context,
    WidgetRef ref,
    Booking stay,
  ) async {
    final draft = await showDialog<_LeaveRequestDraft>(
      context: context,
      builder: (_) => const _LeaveRequestForm(),
    );
    if (draft == null || !context.mounted) return;
    final now = DateTime.now();
    final submitted = ref
        .read(leaveRequestsProvider.notifier)
        .submit(
          LeaveRequest(
            id: 'leave_${now.microsecondsSinceEpoch}',
            pgId: stay.pgId,
            bookingId: stay.id,
            tenantName: stay.guestName,
            tenantPhone: stay.phone,
            bedId: stay.bedCode ?? '',
            roomNumber: roomAndBed(stay).room,
            requestedMoveOut: draft.moveOut,
            reason: draft.reason,
            remarks: draft.remarks,
            status: LeaveRequestStatus.pending,
            createdAt: now,
            updatedAt: now,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          submitted
              ? 'Leave request submitted. Your bed remains occupied.'
              : 'You already have an active leave request.',
        ),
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
}

class _LeaveRequestStatusCard extends StatelessWidget {
  const _LeaveRequestStatusCard({
    required this.request,
    required this.onCancel,
  });

  final LeaveRequest request;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final color = switch (request.status) {
      LeaveRequestStatus.pending => AppColors.notice,
      LeaveRequestStatus.approved => AppColors.paid,
      LeaveRequestStatus.rejected => AppColors.vacant,
      LeaveRequestStatus.cancelled => AppColors.textMuted,
      LeaveRequestStatus.completed => AppColors.primary,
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
                  'Leave request',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  request.status.label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Move-out: ${formatDate(request.requestedMoveOut)}'),
          Text('Reason: ${request.reason}'),
          if (request.remarks.isNotEmpty) Text(request.remarks),
          if (request.ownerResponse != null &&
              request.ownerResponse!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Owner response',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(request.ownerResponse!),
          ],
          if (onCancel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onCancel,
              child: const Text('Cancel request'),
            ),
          ],
        ],
      ),
    );
  }
}

class _LeaveRequestDraft {
  const _LeaveRequestDraft({
    required this.moveOut,
    required this.reason,
    required this.remarks,
  });

  final DateTime moveOut;
  final String reason;
  final String remarks;
}

class _LeaveRequestForm extends StatefulWidget {
  const _LeaveRequestForm();

  @override
  State<_LeaveRequestForm> createState() => _LeaveRequestFormState();
}

class _LeaveRequestFormState extends State<_LeaveRequestForm> {
  final _form = GlobalKey<FormState>();
  final _remarks = TextEditingController();
  DateTime? _moveOut;
  String _reason = 'Personal reasons';
  String? _error;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 2),
      initialDate: _moveOut ?? today.add(const Duration(days: 1)),
    );
    if (selected != null) setState(() => _moveOut = selected);
  }

  void _submit() {
    if (!_form.currentState!.validate() || _moveOut == null) {
      setState(() => _error = 'Choose your requested move-out date.');
      return;
    }
    Navigator.of(context).pop(
      _LeaveRequestDraft(
        moveOut: _moveOut!,
        reason: _reason,
        remarks: _remarks.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request leave'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  _moveOut == null
                      ? 'Requested move-out date'
                      : formatDate(_moveOut!),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: const [
                  DropdownMenuItem(
                    value: 'Personal reasons',
                    child: Text('Personal reasons'),
                  ),
                  DropdownMenuItem(
                    value: 'Job change',
                    child: Text('Job change'),
                  ),
                  DropdownMenuItem(
                    value: 'Moving to another PG',
                    child: Text('Moving to another PG'),
                  ),
                  DropdownMenuItem(
                    value: 'Health reasons',
                    child: Text('Health reasons'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _reason = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _remarks,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Additional remarks (optional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Submit')),
      ],
    );
  }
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
  final user = ref.read(authProvider);
  final warden = assignedWardenForPg(ref.read(staffProvider), stay.pgId);
  ref
      .read(complaintsProvider.notifier)
      .raise(
        pgId: stay.pgId,
        tenantId: user?.phone ?? stay.phone,
        tenantName: stay.guestName,
        roomId: roomAndBed(stay).room,
        roomNumber: stay.bedCode ?? 'Not assigned',
        assignedWardenId: warden?.id ?? Complaint.unassignedWardenId,
        category: ComplaintCategory.general,
        title: draft.title,
        detail: draft.detail,
      );
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Complaint submitted.')));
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

class _TenantRequestDraft {
  const _TenantRequestDraft({required this.title, required this.detail});

  final String title;
  final String detail;
}

class _TenantRequestForm extends StatefulWidget {
  const _TenantRequestForm();

  @override
  State<_TenantRequestForm> createState() => _TenantRequestFormState();
}

class _TenantRequestFormState extends State<_TenantRequestForm> {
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
      title: const Text('Raise a Request'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Request'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a short request title.'
                  : null,
            ),
            TextFormField(
              controller: _detail,
              decoration: const InputDecoration(labelText: 'Details'),
              minLines: 2,
              maxLines: 4,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Describe what you need.'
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
              _TenantRequestDraft(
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
