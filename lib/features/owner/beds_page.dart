import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.paid,
        foregroundColor: Colors.white,
        tooltip: 'Add room',
        onPressed: () => _editRoom(context, pg),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppDecorations.card,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _initials(pg.name),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pg.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${pg.area} · ${pg.floors} ${pg.floors == 1 ? 'floor' : 'floors'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _addFloor(context, pg),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Floor'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(104, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _Legend(),
            const SizedBox(height: 16),
            _FloorTabs(
              floors: pg.floors,
              selected: _floor,
              onChanged: (floor) => setState(() => _floor = floor),
            ),
            const SizedBox(height: 16),
            if (rooms.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 32,
                  horizontal: 16,
                ),
                decoration: AppDecorations.card,
                child: Column(
                  children: [
                    const Icon(
                      Icons.meeting_room_outlined,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Rooms are there!',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _editRoom(context, pg),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Rooms'),
                    ),
                  ],
                ),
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
                      onAddBed: () => _addBed(context, pg, room),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.03, end: 0),
          ],
        ),
      ),
    );
  }

  Future<void> _editRoom(BuildContext context, Pg pg, {Room? room}) async {
    final result = await showDialog<Room>(
      context: context,
      builder: (context) => _RoomEditorDialog(
        pgId: pg.id,
        floors: pg.floors,
        initialFloor: _floor,
        room: room,
      ),
    );
    if (result == null || !context.mounted) {
      return;
    }

    final saved = room == null
        ? ref.read(roomsProvider.notifier).addRoom(result)
        : ref.read(roomsProvider.notifier).updateRoom(result);
    final error = room == null
        ? ref.read(roomsProvider.notifier).validateRoom(result)
        : null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? room == null
                    ? 'Room ${result.number} added.'
                    : 'Room ${result.number} updated.'
              : error ?? 'Unable to save. Check the occupied beds.',
        ),
      ),
    );
  }

  Future<void> _addFloor(BuildContext context, Pg pg) async {
    final nextFloor = pg.floors + 1;
    final updated = pg.copyWith(floors: nextFloor);
    final saved = ref.read(ownerPgsProvider.notifier).update(updated);
    if (!context.mounted) return;
    if (saved) {
      setState(() => _floor = nextFloor);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Floor $nextFloor added.')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to add the floor.')));
    }
  }

  void _addBed(BuildContext context, Pg pg, Room room) {
    final roomBeds = ref
        .read(ownerBedsProvider)
        .where((bed) => bed.roomId == room.id)
        .toList();
    if (roomBeds.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A room can have up to 4 beds.')),
      );
      return;
    }
    final usedCodes = roomBeds.map((bed) => bed.code).toSet();
    String code = '';
    for (var index = 0; index < 26; index++) {
      final candidate = String.fromCharCode(65 + index);
      if (!usedCodes.contains(candidate)) {
        code = candidate;
        break;
      }
    }
    if (code.isEmpty) return;
    ref.read(ownerBedsProvider.notifier).addBeds([
      Bed(
        id: '${room.id}$code',
        roomId: room.id,
        code: code,
        status: BedStatus.vacant,
      ),
    ]);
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

String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    return 'PG';
  }
  if (words.length == 1) {
    return words.first
        .substring(0, words.first.length > 2 ? 2 : words.first.length)
        .toUpperCase();
  }
  return '${words.first[0]}${words.last[0]}'.toUpperCase();
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _LegendItem(
          color: AppColors.border,
          label: 'Available',
          outlined: true,
        ),
        _LegendItem(color: AppColors.paid, label: 'Occupied'),
        _LegendItem(
          color: AppColors.primary,
          label: 'Reserved',
          calendar: true,
        ),
        _LegendItem(color: AppColors.due, label: 'Overdue'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.outlined = false,
    this.calendar = false,
  });

  final Color color;
  final String label;
  final bool outlined;
  final bool calendar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        calendar
            ? const Icon(
                Icons.calendar_today,
                size: 14,
                color: AppColors.primary,
              )
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                  border: outlined
                      ? Border.all(color: AppColors.textMuted)
                      : null,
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var floor = 1; floor <= floors; floor++) ...[
            if (floor > 1) const SizedBox(width: 8),
            SizedBox(
              width: 108,
              child: Material(
                color: floor == selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChanged(floor),
                  child: Container(
                    height: 44,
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
                        color: floor == selected
                            ? Colors.white
                            : AppColors.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.room,
    required this.beds,
    required this.onEdit,
    required this.onDelete,
    required this.onAddBed,
  });

  final Room room;
  final List<Bed> beds;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddBed;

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Room ${room.number}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${room.sharing.cardLabel} · ${room.ac ? 'AC' : 'Non-AC'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${beds.where((bed) => bed.status == BedStatus.vacant).length} vacant',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < beds.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  SizedBox(width: 76, child: _BedTile(bed: beds[i])),
                ],
                const SizedBox(width: 8),
                if (beds.length < 4)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onAddBed,
                    child: Container(
                      width: 76,
                      height: 76,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, color: Colors.white),
                          Text(
                            'Add bed',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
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
    required this.initialFloor,
    this.room,
  });

  final String pgId;
  final int floors;
  final int initialFloor;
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
    _floor = widget.room?.floor ?? widget.initialFloor;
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
    if (!RegExp(r'^\d{3}$').hasMatch(number)) {
      setState(() => _error = 'Use a 3-digit room number.');
      return;
    }
    Navigator.of(context).pop(
      Room(
        id: widget.room?.id ?? '${widget.pgId}_$number',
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _number,
              enabled: widget.room == null,
              keyboardType: TextInputType.number,
              maxLength: 3,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Room number',
                hintText: '3-digit room number',
                counterText: '',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 6),
            Text(
              'Use a 3-digit room number.',
              style: Theme.of(context).textTheme.bodySmall,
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
            Text(
              'Room capacity',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sharing in SharingType.values)
                  ChoiceChip(
                    label: Text(sharing.label),
                    selected: _sharing == sharing,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _sharing = sharing);
                      }
                    },
                  ),
              ],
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

class _BedTile extends ConsumerWidget {
  const _BedTile({required this.bed});

  final Bed bed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vacant = bed.status == BedStatus.vacant;
    final tenant = bed.tenantId == null
        ? null
        : ref
              .watch(tenantsProvider)
              .where((item) => item.id == bed.tenantId)
              .firstOrNull;
    final tenantName = tenant?.name.split(' ').first;

    return Material(
      color: vacant ? Colors.white : AppColors.paid,
      borderRadius: BorderRadius.circular(12),
      elevation: 0,
      child: InkWell(
        key: ValueKey('bed-${bed.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => showBedSheet(context, bed.id),
        child: Container(
          height: 64,
          decoration: vacant
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                )
              : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.bed,
                size: 22,
                color: vacant ? AppColors.textMuted : Colors.white,
              ),
              Text(
                vacant ? bed.code : (tenantName ?? bed.code),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: vacant ? AppColors.textMuted : Colors.white,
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
