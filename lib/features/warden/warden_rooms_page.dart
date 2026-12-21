import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/models/tenant.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_models.dart';

class WardenRoomsPage extends ConsumerStatefulWidget {
  const WardenRoomsPage({super.key});

  @override
  ConsumerState<WardenRoomsPage> createState() => _WardenRoomsPageState();
}

class _WardenRoomsPageState extends ConsumerState<WardenRoomsPage> {
  final _search = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pgId = currentWardenAssignment(ref)?.pgId;
    final tasks = {
      for (final task in ref.watch(roomTasksProvider)) task.roomId: task,
    };
    final rooms = [
      for (final room in ref.watch(roomsProvider))
        if (room.pgId == pgId) room,
    ]..sort((a, b) => a.number.compareTo(b.number));
    final beds = ref.watch(ownerBedsProvider);
    final tenants = ref.watch(tenantsProvider);
    final query = _search.text.trim().toLowerCase();
    final visibleRooms = [
      for (final room in rooms)
        if (_matchesRoom(room, beds, tenants, tasks, query, _filter)) room,
    ];
    final floors = <int, List<Room>>{};
    for (final room in visibleRooms) {
      floors.putIfAbsent(room.floor, () => []).add(room);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Rooms', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search room or tenant',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in const [
                'All',
                'Vacant',
                'Occupied',
                'Maintenance',
              ]) ...[
                ChoiceChip(
                  label: Text(filter),
                  selected: _filter == filter,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _filter = filter),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (visibleRooms.isEmpty)
          const EmptyState(
            icon: Icons.meeting_room_outlined,
            title: 'No rooms found',
            message: 'Try another search or filter.',
          )
        else
          for (final floor in floors.keys.toList()..sort()) ...[
            Text('Floor $floor', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final room in floors[floor]!) ...[
              _RoomCard(
                room: room,
                cleaned: tasks[room.id]?.cleaned ?? false,
                beds: [
                  for (final bed in beds)
                    if (bed.roomId == room.id) bed,
                ],
                tenants: tenants,
                maintenance: tasks[room.id]?.needsRepair ?? false,
                onBedTap: (bed) => _openBed(context, room, bed, tenants),
                onCleaned: (value) => ref
                    .read(roomTasksProvider.notifier)
                    .setCleaned(room.id, value),
                onMaintenance: (value) => ref
                    .read(roomTasksProvider.notifier)
                    .setRepair(room.id, value),
              ),
              const SizedBox(height: 12),
            ],
          ],
      ],
    );
  }

  bool _matchesRoom(
    Room room,
    List<Bed> beds,
    List<Tenant> tenants,
    Map<String, RoomTask> tasks,
    String query,
    String filter,
  ) {
    final roomBeds = [
      for (final bed in beds)
        if (bed.roomId == room.id) bed,
    ];
    final tenantNames = [
      for (final bed in roomBeds)
        for (final tenant in tenants)
          if (tenant.id == bed.tenantId) tenant.name,
    ];
    final searchMatch =
        query.isEmpty ||
        room.number.toLowerCase().contains(query) ||
        tenantNames.any((name) => name.toLowerCase().contains(query));
    if (!searchMatch) return false;
    if (filter == 'All') return true;
    if (filter == 'Maintenance') {
      return tasks[room.id]?.needsRepair == true;
    }
    if (filter == 'Vacant') {
      return roomBeds.any((bed) => bed.status == BedStatus.vacant);
    }
    return roomBeds.any(
      (bed) => bed.status != BedStatus.vacant && bed.tenantId != null,
    );
  }

  Future<void> _openBed(
    BuildContext context,
    Room room,
    Bed bed,
    List<Tenant> tenants,
  ) async {
    final tenant = tenants.where((item) => item.id == bed.tenantId).firstOrNull;
    final maintenance =
        ref
            .read(roomTasksProvider)
            .where((task) => task.roomId == room.id)
            .firstOrNull
            ?.needsRepair ??
        false;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Room ${room.number} · Bed ${bed.code}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (tenant != null) ...[
              Text(tenant.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(tenant.phone, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => launchUrl(
                  Uri(scheme: 'tel', path: '+91${tenant.phone}'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.call),
                label: const Text('Call tenant'),
              ),
            ] else
              const EmptyState(
                icon: Icons.bed_outlined,
                title: 'No tenant assigned',
                message: 'This bed is available.',
              ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                ref
                    .read(roomTasksProvider.notifier)
                    .setRepair(room.id, !maintenance);
                Navigator.of(context).pop();
              },
              child: Text(
                maintenance ? 'Mark room ready' : 'Mark as maintenance',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.room,
    required this.cleaned,
    required this.beds,
    required this.tenants,
    required this.maintenance,
    required this.onBedTap,
    required this.onCleaned,
    required this.onMaintenance,
  });

  final Room room;
  final bool cleaned;
  final List<Bed> beds;
  final List<Tenant> tenants;
  final bool maintenance;
  final ValueChanged<Bed> onBedTap;
  final ValueChanged<bool> onCleaned;
  final ValueChanged<bool> onMaintenance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Room ${room.number}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(
                label: maintenance ? 'Maintenance' : 'Ready',
                color: maintenance ? AppColors.notice : AppColors.paid,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final bed in beds)
                InkWell(
                  onTap: () => onBedTap(bed),
                  borderRadius: BorderRadius.circular(999),
                  child: StatusChip(
                    label: maintenance
                        ? '${bed.code} · Maintenance'
                        : '${bed.code} · ${bed.status == BedStatus.vacant ? 'Vacant' : 'Occupied'}',
                    color: maintenance
                        ? AppColors.notice
                        : bed.status == BedStatus.vacant
                        ? AppColors.paid
                        : const Color(0xFF2563EB),
                  ),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cleaned\nசுத்தம்'),
            value: cleaned,
            onChanged: onCleaned,
            activeColor: AppColors.paid,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Needs repair\nபழுது'),
            value: maintenance,
            onChanged: onMaintenance,
            activeColor: AppColors.due,
          ),
        ],
      ),
    );
  }
}
