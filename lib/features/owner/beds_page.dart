import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/stat_card.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/owner/bed_sheet.dart';

class BedsPage extends ConsumerStatefulWidget {
  const BedsPage({super.key});

  @override
  ConsumerState<BedsPage> createState() => _BedsPageState();
}

class _BedsPageState extends ConsumerState<BedsPage> {
  int _floor = 1;
  int _refreshTick = 0;

  Future<void> _refresh() async {
    setState(() => _refreshTick++);
    await Future<void>.delayed(const Duration(milliseconds: 650));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final pg = ref.watch(currentOwnerPgProvider);
    final allRooms = ref
        .watch(roomsProvider)
        .where((room) => room.pgId == pg.id)
        .toList();
    final roomIds = allRooms.map((room) => room.id).toSet();
    final beds = ref
        .watch(ownerBedsProvider)
        .where((bed) => roomIds.contains(bed.roomId))
        .toList();
    final rooms = allRooms.where((room) => room.floor == _floor).toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    final total = beds.length;
    final vacant = beds.where((bed) => bed.status == BedStatus.vacant).length;
    final occupied = total - vacant;
    final due = beds.where((bed) => bed.status == BedStatus.due).length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Hello, ${user?.name ?? 'Owner'}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(pg.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                pg.area,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
              const _VerifiedBadge(),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Total beds',
                  value: '$total',
                  icon: Icons.bed_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatCard(
                  label: 'Occupied',
                  value: '$occupied',
                  icon: Icons.person_outline,
                  color: AppColors.paid,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Vacant',
                  value: '$vacant',
                  icon: Icons.door_front_door_outlined,
                  color: AppColors.vacant,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StatCard(
                  label: 'Due',
                  value: '$due',
                  icon: Icons.schedule,
                  color: AppColors.due,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _VacantBanner(count: vacant),
          const SizedBox(height: 16),
          const _Legend(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _FloorTabs(
                  floors: pg.floors,
                  selected: _floor,
                  onChanged: (floor) => setState(() => _floor = floor),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Add room',
                onPressed: () => _editRoom(context, pg),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (rooms.isEmpty)
            const EmptyState(
              icon: Icons.meeting_room_outlined,
              title: 'No rooms on this floor',
              message: 'Add a room to start assigning beds and tenants.',
            )
          else
            Column(
              key: ValueKey('$_floor-$_refreshTick'),
              children: [
                for (final room in rooms) ...[
                  _RoomCard(
                    room: room,
                    beds: [
                      for (final bed in beds)
                        if (bed.roomId == room.id) bed,
                    ]..sort((a, b) => a.code.compareTo(b.code)),
                    onEdit: () => _editRoom(context, pg, room: room),
                    onDelete: () => _deleteRoom(context, room),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.03, end: 0),
        ],
      ),
    );
  }

  Future<void> _editRoom(BuildContext context, Pg pg, {Room? room}) async {
    final result = await showDialog<Room>(
      context: context,
      builder: (context) =>
          _RoomEditorDialog(pgId: pg.id, floors: pg.floors, room: room),
    );
    if (result == null || !context.mounted) {
      return;
    }

    final saved = room == null
        ? ref.read(roomsProvider.notifier).addRoom(result)
        : ref.read(roomsProvider.notifier).updateRoom(result);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? room == null
                    ? 'Room ${result.number} added.'
                    : 'Room ${result.number} updated.'
              : 'Unable to save. Check the room number and occupied beds.',
        ),
      ),
    );
  }

  Future<void> _deleteRoom(BuildContext context, Room room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove room ${room.number}?'),
        content: const Text(
          'A room can only be removed when all of its beds are vacant.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final removed = ref.read(roomsProvider.notifier).removeRoom(room.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          removed
              ? 'Room ${room.number} removed.'
              : 'Move out every tenant before removing this room.',
        ),
      ),
    );
  }
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.paid.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified, size: 14, color: AppColors.paid),
          SizedBox(width: 4),
          Text(
            'Admin Verified',
            style: TextStyle(
              color: AppColors.paid,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _VacantBanner extends StatelessWidget {
  const _VacantBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count == 1
        ? '1 bed is vacant and visible to tenants'
        : '$count beds are vacant and visible to tenants';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const _LiveDot(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: AppColors.paid,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.paid.withValues(alpha: 0.45),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _LegendItem(color: AppColors.paid, label: 'Paid'),
        _LegendItem(color: AppColors.vacant, label: 'Vacant'),
        _LegendItem(color: AppColors.due, label: 'Due on 25th'),
        _LegendItem(color: AppColors.notice, label: 'Notice period'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _FloorTabs extends StatelessWidget {
  const _FloorTabs({
    required this.floors,
    required this.selected,
    required this.onChanged,
  });

  final int floors;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var floor = 1; floor <= floors; floor++) ...[
          if (floor > 1) const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: floor == selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onChanged(floor),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: floor == selected
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Floor $floor',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: floor == selected ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.room,
    required this.beds,
    required this.onEdit,
    required this.onDelete,
  });

  final Room room;
  final List<Bed> beds;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
              Text(
                'Room ${room.number}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  room.sharing.cardLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 8),
              _AcBadge(ac: room.ac),
              PopupMenuButton<String>(
                tooltip: 'Room actions',
                onSelected: (action) {
                  if (action == 'edit') {
                    onEdit();
                  } else {
                    onDelete();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit room')),
                  PopupMenuItem(value: 'delete', child: Text('Remove room')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < beds.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _BedTile(bed: beds[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomEditorDialog extends StatefulWidget {
  const _RoomEditorDialog({
    required this.pgId,
    required this.floors,
    this.room,
  });

  final String pgId;
  final int floors;
  final Room? room;

  @override
  State<_RoomEditorDialog> createState() => _RoomEditorDialogState();
}

class _RoomEditorDialogState extends State<_RoomEditorDialog> {
  late final TextEditingController _number;
  late int _floor;
  late SharingType _sharing;
  late bool _ac;
  String? _error;

  @override
  void initState() {
    super.initState();
    _number = TextEditingController(text: widget.room?.number);
    _floor = widget.room?.floor ?? 1;
    _sharing = widget.room?.sharing ?? SharingType.three;
    _ac = widget.room?.ac ?? false;
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _save() {
    final number = _number.text.trim();
    if (!RegExp(r'^\d{3}$').hasMatch(number) || !number.startsWith('$_floor')) {
      setState(
        () => _error = 'Use a 3-digit room number starting with its floor.',
      );
      return;
    }
    Navigator.of(context).pop(
      Room(
        id:
            widget.room?.id ??
            (widget.pgId == AppConstants.ownerPgId
                ? number
                : '${widget.pgId}_$number'),
        pgId: widget.room?.pgId ?? widget.pgId,
        floor: _floor,
        number: number,
        sharing: _sharing,
        ac: _ac,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.room == null ? 'Add room' : 'Edit room'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _number,
              enabled: widget.room == null,
              keyboardType: TextInputType.number,
              maxLength: 3,
              decoration: const InputDecoration(
                labelText: 'Room number',
                counterText: '',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _floor,
              decoration: const InputDecoration(labelText: 'Floor'),
              items: [
                for (var floor = 1; floor <= widget.floors; floor++)
                  DropdownMenuItem(value: floor, child: Text('Floor $floor')),
              ],
              onChanged: widget.room == null
                  ? (value) {
                      if (value != null) {
                        setState(() {
                          _floor = value;
                          _error = null;
                        });
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SharingType>(
              value: _sharing,
              decoration: const InputDecoration(labelText: 'Sharing'),
              items: [
                for (final sharing in SharingType.values)
                  DropdownMenuItem(value: sharing, child: Text(sharing.label)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _sharing = value);
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Air conditioning'),
              value: _ac,
              onChanged: (value) => setState(() => _ac = value),
            ),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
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

class _AcBadge extends StatelessWidget {
  const _AcBadge({required this.ac});

  final bool ac;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ac
            ? AppColors.accent.withValues(alpha: 0.2)
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        ac ? 'AC' : 'Non-AC',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: ac ? const Color(0xFF92400E) : AppColors.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({required this.bed});

  final Bed bed;

  @override
  Widget build(BuildContext context) {
    final color = switch (bed.status) {
      BedStatus.paid => AppColors.paid,
      BedStatus.due => AppColors.due,
      BedStatus.notice => AppColors.notice,
      BedStatus.vacant => AppColors.vacant,
    };
    final foreground = bed.status == BedStatus.notice
        ? const Color(0xFF713F12)
        : Colors.white;
    final short = switch (bed.status) {
      BedStatus.paid => 'Paid',
      BedStatus.due => 'Due',
      BedStatus.notice => 'Notice',
      BedStatus.vacant => 'Vacant',
    };

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: ValueKey('bed-${bed.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => showBedSheet(context, bed.id),
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                bed.code,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: foreground),
              ),
              Text(
                short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: foreground,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
