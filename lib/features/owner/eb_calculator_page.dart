import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/eb_split.dart';

class EbCalculatorPage extends ConsumerStatefulWidget {
  const EbCalculatorPage({super.key});

  @override
  ConsumerState<EbCalculatorPage> createState() => _EbCalculatorPageState();
}

class _EbCalculatorPageState extends ConsumerState<EbCalculatorPage> {
  final _previous = TextEditingController(text: '12450');
  final _current = TextEditingController(text: '12680');
  final _rate = TextEditingController(text: '8');
  String? _roomId;

  @override
  void dispose() {
    _previous.dispose();
    _current.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _occupiedRooms();
    final roomId = _roomId ?? (rooms.isEmpty ? null : rooms.first.id);
    final selected = rooms.where((room) => room.id == roomId).firstOrNull;
    final mates = selected == null ? <_Mate>[] : _mates(selected.id);
    final split = calculateEbSplit(
      previous: int.tryParse(_previous.text.trim()) ?? -1,
      current: int.tryParse(_current.text.trim()) ?? -1,
      rate: double.tryParse(_rate.text.trim()) ?? -1,
      roommates: mates.length,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('EB calculator')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Split the meter bill across the room.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          if (rooms.isEmpty)
            const EmptyState(
              icon: Icons.bolt_outlined,
              title: 'No occupied rooms',
              message: 'EB can be split once a room has tenants.',
            )
          else ...[
            DropdownButtonFormField<String>(
              value: selected?.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Room'),
              items: [
                for (final room in rooms)
                  DropdownMenuItem(
                    value: room.id,
                    child: Text(
                      'Room ${room.number} · Floor ${room.floor}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _roomId = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _previous,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Previous reading'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _current,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Current reading'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(labelText: 'Rate per unit'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (mates.isEmpty)
              const EmptyState(
                icon: Icons.groups_outlined,
                title: 'Room is empty',
                message: 'Choose a room that still has tenants.',
              )
            else if (split == null)
              Text(
                'Current reading has to be higher than the previous one.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.vacant),
              )
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: AppDecorations.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total bill',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatInr(split.total),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${split.units} units × ₹${_rate.text.trim()}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    for (var i = 0; i < mates.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${mates[i].tenant.name} · Bed ${mates[i].bedCode}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatInr(split.shares[i]),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Add to rent',
                onPressed: () => _addToRent(mates, split),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _addToRent(List<_Mate> mates, EbSplit split) {
    final tenants = ref.read(tenantsProvider.notifier);
    final ledger = ref.read(rentLedgerProvider.notifier);
    final rows = ref.read(rentRowsProvider);
    for (var i = 0; i < mates.length; i++) {
      final mate = mates[i];
      final status = rows
          .where((row) => row.tenant.id == mate.tenant.id)
          .firstOrNull
          ?.status;
      tenants.addEbShare(mate.tenant.id, split.shares[i]);
      if (status == RentCollectionStatus.paid) {
        ledger.markChargePending(mate.tenant.id);
      }
    }
    final room = mates.first.roomNumber;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${formatInr(split.total)} across ${mates.length} roommates in room $room.',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  List<Room> _occupiedRooms() {
    final beds = ref.watch(ownerBedsProvider);
    return [
      for (final room in ref.watch(roomsProvider))
        if (beds.any(
          (bed) => bed.roomId == room.id && bed.status != BedStatus.vacant,
        ))
          room,
    ];
  }

  List<_Mate> _mates(String roomId) {
    final tenants = {
      for (final tenant in ref.watch(tenantsProvider)) tenant.id: tenant,
    };
    final beds =
        ref
            .watch(ownerBedsProvider)
            .where(
              (bed) =>
                  bed.roomId == roomId &&
                  bed.tenantId != null &&
                  bed.status != BedStatus.vacant,
            )
            .toList()
          ..sort((a, b) => a.code.compareTo(b.code));
    return [
      for (final bed in beds)
        if (tenants[bed.tenantId] != null)
          _Mate(
            tenant: tenants[bed.tenantId]!,
            bedCode: bed.code,
            roomNumber: bed.roomId,
          ),
    ];
  }
}

class _Mate {
  const _Mate({
    required this.tenant,
    required this.bedCode,
    required this.roomNumber,
  });

  final Tenant tenant;
  final String bedCode;
  final String roomNumber;
}
