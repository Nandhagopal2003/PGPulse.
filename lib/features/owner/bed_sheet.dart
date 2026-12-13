import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showBedSheet(BuildContext context, String bedId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: BedSheet(bedId: bedId),
      );
    },
  );
}

class BedSheet extends ConsumerStatefulWidget {
  const BedSheet({super.key, required this.bedId});

  final String bedId;

  @override
  ConsumerState<BedSheet> createState() => _BedSheetState();
}

class _BedSheetState extends ConsumerState<BedSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _rent = TextEditingController();
  late DateTime _checkIn;
  late DateTime _checkOut;
  late bool _occupied;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _checkIn = DateTime(now.year, now.month, now.day);
    _checkOut = DateTime(now.year, now.month + 6, now.day);
    final bed = ref
        .read(ownerBedsProvider)
        .firstWhere((item) => item.id == widget.bedId);
    final room = ref
        .read(roomsProvider)
        .firstWhere((item) => item.id == bed.roomId);
    _occupied = bed.status != BedStatus.vacant;
    _rent.text = room.sharing == SharingType.two ? '7200' : '6500';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _rent.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool checkIn}) async {
    final initial = checkIn ? _checkIn : _checkOut;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2028, 12, 31),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _error = null;
      if (checkIn) {
        _checkIn = picked;
        if (!_checkOut.isAfter(_checkIn)) {
          _checkOut = DateTime(picked.year, picked.month + 1, picked.day);
        }
      } else {
        _checkOut = picked;
      }
    });
  }

  void _toggle(bool occupied) {
    setState(() {
      _occupied = occupied;
      _error = null;
    });
    if (!occupied) {
      ref.read(ownerBedsProvider.notifier).markVacant(widget.bedId);
    }
  }

  void _save(Bed bed, Room room) {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final rent = int.tryParse(_rent.text.trim());
    if (name.length < 2) {
      setState(() => _error = 'Enter the tenant name.');
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    if (rent == null || rent <= 0) {
      setState(() => _error = 'Enter the monthly rent.');
      return;
    }
    if (!_checkOut.isAfter(_checkIn)) {
      setState(() => _error = 'Check-out has to be after check-in.');
      return;
    }

    final assigned = ref
        .read(ownerBedsProvider.notifier)
        .assignTenant(
          Tenant(
            id: 'tenant_${bed.id}',
            name: name,
            phone: phone,
            rent: rent,
            ebShare: 500,
            checkIn: _checkIn,
            checkOut: _checkOut,
            bedId: bed.id,
            pgId: room.pgId,
            roomNumber: room.number,
            bedCode: bed.code,
          ),
        );
    if (!assigned) {
      setState(() => _error = 'This bed is no longer available.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('$name assigned to bed ${bed.id}')),
    );
  }

  Future<void> _call(String phone) async {
    final uri = Uri(scheme: 'tel', path: '+91$phone');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage('Could not start a call to +91 ${formatPhone(phone)}');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not start a call to +91 ${formatPhone(phone)}');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showQr(Bed bed, Room room) {
    final pgName = ref
        .read(currentOwnerPgsProvider)
        .where((pg) => pg.id == room.pgId)
        .firstOrNull
        ?.name;
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Bed ${bed.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  data: 'PGPULSE|${room.pgId}|${bed.id}',
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${pgName ?? 'PG'} · Room ${room.number} · Bed ${bed.code}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Show this to the tenant to check in.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bed = ref
        .watch(ownerBedsProvider)
        .firstWhere((item) => item.id == widget.bedId);
    final room = ref
        .watch(roomsProvider)
        .firstWhere((item) => item.id == bed.roomId);
    final tenant = ref
        .watch(tenantsProvider)
        .where((item) => item.id == bed.tenantId)
        .firstOrNull;
    final showDetails =
        _occupied && tenant != null && bed.status != BedStatus.vacant;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Room ${room.number} · Bed ${bed.code}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${room.sharing.cardLabel} · ${room.ac ? 'AC' : 'Non-AC'}',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Occupied')),
              ButtonSegment(value: false, label: Text('Vacant')),
            ],
            selected: {_occupied},
            onSelectionChanged: (value) => _toggle(value.first),
          ),
          const SizedBox(height: 16),
          if (showDetails)
            _TenantDetails(
              tenant: tenant,
              bed: bed,
              onCall: () => _call(tenant.phone),
              onRemind: () => _showMessage(
                'Rent reminder sent to ${tenant.name} for ${formatInr(tenant.rent)}',
              ),
            )
          else ...[
            Text(
              'Assign tenant',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              _occupied
                  ? 'Save to mark the bed paid.'
                  : 'This bed is vacant and visible to tenants.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('assign_name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tenant name',
                hintText: 'Karthik',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('assign_phone'),
              controller: _phone,
              keyboardType: TextInputType.number,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Phone',
                prefixText: '+91 ',
                counterText: '',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('assign_rent'),
              controller: _rent,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Monthly rent',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'Check-in',
                    value: formatDate(_checkIn),
                    onTap: () => _pickDate(checkIn: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateField(
                    label: 'Check-out',
                    value: formatDate(_checkOut),
                    onTap: () => _pickDate(checkIn: false),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
              ),
            ],
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Save tenant',
              onPressed: () => _save(bed, room),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _showQr(bed, room),
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Generate QR'),
            ),
          ],
        ],
      ),
    );
  }
}

class _TenantDetails extends StatelessWidget {
  const _TenantDetails({
    required this.tenant,
    required this.bed,
    required this.onCall,
    required this.onRemind,
  });

  final Tenant tenant;
  final Bed bed;
  final VoidCallback onCall;
  final VoidCallback onRemind;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tenant.name, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          '+91 ${formatPhone(tenant.phone)}',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),
        StatusChip.bed(bed.status),
        const SizedBox(height: 16),
        _DetailRow(label: 'Rent', value: formatInr(tenant.rent)),
        _DetailRow(label: 'EB share', value: formatInr(tenant.ebShare)),
        _DetailRow(label: 'Check-in', value: formatDate(tenant.checkIn)),
        _DetailRow(
          label: 'Check-out',
          value: tenant.checkOut == null
              ? 'Not set'
              : formatDate(tenant.checkOut!),
        ),
        if (bed.rentDueDate != null)
          _DetailRow(label: 'Due on', value: formatDate(bed.rentDueDate!)),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onCall,
          icon: const Icon(Icons.call),
          label: const Text('Call'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: onRemind,
          icon: const Icon(Icons.notifications_none),
          label: const Text('Send reminder'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
