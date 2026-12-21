import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/core/widgets/stat_card.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/room.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/warden/warden_models.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_style.dart';

class WardenHomePage extends ConsumerWidget {
  const WardenHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(staffProvider);
    final staff = currentWardenAssignment(ref);
    final pg = ref
        .watch(ownerPgsProvider)
        .where((item) => item.id == staff?.pgId)
        .firstOrNull;
    final pgName = pg?.name ?? staff?.building ?? 'No assigned PG';
    final beds = [
      for (final bed in ref.watch(ownerBedsProvider))
        if (ref
            .watch(roomsProvider)
            .any((room) => room.id == bed.roomId && room.pgId == staff?.pgId))
          bed,
    ];
    final vacantBeds = beds
        .where((bed) => bed.status == BedStatus.vacant)
        .length;
    final complaints = [
      for (final complaint in ref.watch(complaintsProvider))
        if (complaint.pgId == staff?.pgId &&
            complaint.status != ComplaintStatus.resolved)
          complaint,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final pendingRequests = [
      for (final request in ref.watch(leaveRequestsProvider))
        if (request.pgId == staff?.pgId &&
            request.status == LeaveRequestStatus.pending)
          request,
    ];
    final today = DateTime.now();
    final log = ref
        .watch(gateLogProvider)
        .where((event) => event.pgId == staff?.pgId)
        .toList();
    final checkIns = gateEventsOn(log, today, arriving: true);
    final checkOuts = gateEventsOn(log, today, arriving: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const LimitedAccessNote(),
        const SizedBox(height: 12),
        Text(pgName, style: Theme.of(context).textTheme.headlineMedium),
        if (pg != null) ...[
          const SizedBox(height: 4),
          Text(
            '${pg.area} · ${pg.address}',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Today · ${formatDate(today)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Vacant Beds',
                value: '$vacantBeds',
                icon: Icons.bed_outlined,
                color: AppColors.paid,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                label: 'Open Issues',
                value: '${complaints.length}',
                icon: Icons.report_outlined,
                color: AppColors.due,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StatCard(
          label: 'Pending Requests',
          value: '${pendingRequests.length}',
          icon: Icons.assignment_outlined,
          color: AppColors.notice,
        ),
        const SizedBox(height: 18),
        Text('Needs Attention', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (complaints.isEmpty)
          const EmptyState(
            icon: Icons.check_circle_outline,
            title: 'No urgent issues',
            message: 'There are no open complaints.',
          )
        else
          for (final complaint in complaints.take(3)) ...[
            _ComplaintAttentionCard(complaint: complaint),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 12),
        Text("Today's Snapshot", style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check-ins\n${checkIns.length}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final event in checkIns.take(2))
                        Text(
                          event.personName,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check-outs\n${checkOuts.length}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final event in checkOuts.take(2))
                        Text(
                          event.personName,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        WardenButton(
          english: 'Check-in tenant',
          tamil: 'குடியிருப்பாளர் நுழைவு',
          icon: Icons.login,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CheckInPage()),
            );
          },
        ),
        const SizedBox(height: 12),
        WardenButton(
          english: 'Check-out tenant',
          tamil: 'குடியிருப்பாளர் வெளியேற்றம்',
          icon: Icons.logout,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CheckOutPage()),
            );
          },
        ),
        const SizedBox(height: 12),
        WardenButton(
          english: 'Add visitor',
          tamil: 'விருந்தினர் சேர்க்க',
          icon: Icons.person_add_alt_1,
          filled: false,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const VisitorLogPage()),
            );
          },
        ),
        const SizedBox(height: 12),
        WardenButton(
          english: 'Enter EB reading',
          tamil: 'மின் அளவு பதிவு',
          icon: Icons.bolt,
          filled: false,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const EbReadingPage()),
            );
          },
        ),
      ],
    );
  }
}

class _ComplaintAttentionCard extends ConsumerWidget {
  const _ComplaintAttentionCard({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = switch (complaint.status) {
      ComplaintStatus.open => AppColors.due,
      ComplaintStatus.inProgress => AppColors.notice,
      ComplaintStatus.resolved => AppColors.paid,
    };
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
                  complaint.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(label: complaint.status.label, color: statusColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${complaint.tenantName} · Room ${complaint.roomNumber}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (complaint.status == ComplaintStatus.open)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ref
                        .read(complaintsProvider.notifier)
                        .setStatus(complaint.id, ComplaintStatus.inProgress),
                    child: const Text('Start'),
                  ),
                )
              else
                const Expanded(child: SizedBox()),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => ref
                      .read(complaintsProvider.notifier)
                      .setStatus(complaint.id, ComplaintStatus.resolved),
                  child: const Text('Resolve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CheckInPage extends ConsumerStatefulWidget {
  const CheckInPage({super.key});

  @override
  ConsumerState<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends ConsumerState<CheckInPage> {
  final _name = TextEditingController();
  String? _room;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _assignedRooms(ref);
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in tenant')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'குடியிருப்பாளர் நுழைவு',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            style: const TextStyle(fontSize: 20),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Room',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          RoomChoices(
            rooms: rooms,
            selected: _room,
            onSelected: (room) => setState(() => _room = room),
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Save check-in', onPressed: _save),
        ],
      ),
    );
  }

  void _save() {
    final name = _name.text.trim();
    final room = _room;
    final assignment = currentWardenAssignment(ref);
    if (name.isEmpty || room == null || assignment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a name and select an assigned room.'),
        ),
      );
      return;
    }
    ref
        .read(gateLogProvider.notifier)
        .add(
          personName: name,
          roomNumber: room,
          arriving: true,
          pgId: assignment.pgId,
        );
    Navigator.of(context).pop();
  }
}

class CheckOutPage extends ConsumerWidget {
  const CheckOutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = {for (final room in ref.watch(roomsProvider)) room.id: room};
    final beds = ref.watch(ownerBedsProvider);
    final pgId = currentWardenAssignment(ref)?.pgId;
    final people = [
      for (final tenant in ref.watch(tenantsProvider))
        if (!tenant.left && tenant.pgId == pgId) tenant,
    ]..sort((a, b) => a.name.compareTo(b.name));

    return Scaffold(
      appBar: AppBar(title: const Text('Check-out tenant')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'குடியிருப்பாளர் வெளியேற்றம்',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          for (final tenant in people) ...[
            _ResidentTile(
              name: tenant.name,
              room: _roomNumber(tenant.bedId, beds, rooms),
              onPressed: () => _confirm(
                context,
                ref,
                tenant.name,
                _roomNumber(tenant.bedId, beds, rooms),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    String name,
    String room,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Check out $name?'),
        content: Text('Room $room'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Check out'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) {
      return;
    }
    final assignment = currentWardenAssignment(ref);
    if (assignment == null) {
      return;
    }
    ref
        .read(gateLogProvider.notifier)
        .add(
          personName: name,
          roomNumber: room,
          arriving: false,
          pgId: assignment.pgId,
        );
    Navigator.of(context).pop();
  }
}

class _ResidentTile extends StatelessWidget {
  const _ResidentTile({
    required this.name,
    required this.room,
    required this.onPressed,
  });

  final String name;
  final String room;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(72),
        alignment: Alignment.centerLeft,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.text, width: 1.4),
      ),
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          Text('Room $room', style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}

class VisitorLogPage extends ConsumerStatefulWidget {
  const VisitorLogPage({super.key});

  @override
  ConsumerState<VisitorLogPage> createState() => _VisitorLogPageState();
}

class _VisitorLogPageState extends ConsumerState<VisitorLogPage> {
  final _name = TextEditingController();
  String? _room;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pgId = currentWardenAssignment(ref)?.pgId;
    final visits = ref
        .watch(visitorLogProvider)
        .where((visit) => visit.pgId == pgId)
        .toList();
    final rooms = _assignedRooms(ref);
    return Scaffold(
      appBar: AppBar(title: const Text('Visitor log')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'விருந்தினர் சேர்க்க',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            style: const TextStyle(fontSize: 20),
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Room',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          RoomChoices(
            rooms: rooms,
            selected: _room,
            onSelected: (room) => setState(() => _room = room),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save visitor',
            onPressed: () {
              final name = _name.text.trim();
              final room = _room;
              if (name.isEmpty || room == null || pgId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a name and select an assigned room.'),
                  ),
                );
                return;
              }
              ref
                  .read(visitorLogProvider.notifier)
                  .add(name: name, roomNumber: room, pgId: pgId);
              _name.clear();
              setState(() => _room = null);
            },
          ),
          const SizedBox(height: 20),
          for (final visit in visits) ...[
            _VisitorTile(
              visit: visit,
              onOut: visit.timeOut == null
                  ? () =>
                        ref.read(visitorLogProvider.notifier).markOut(visit.id)
                  : null,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _VisitorTile extends StatelessWidget {
  const _VisitorTile({required this.visit, required this.onOut});

  final VisitorVisit visit;
  final VoidCallback? onOut;

  @override
  Widget build(BuildContext context) {
    final out = visit.timeOut;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.text, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            visit.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${visit.roomNumber}',
            style: const TextStyle(fontSize: 18),
          ),
          Text(
            'In ${formatTime(visit.timeIn)}',
            style: const TextStyle(fontSize: 18),
          ),
          Text(
            out == null ? 'Out —' : 'Out ${formatTime(out)}',
            style: const TextStyle(fontSize: 18),
          ),
          if (onOut != null) ...[
            const SizedBox(height: 8),
            FilledButton(onPressed: onOut, child: const Text('Time out')),
          ],
        ],
      ),
    );
  }
}

class EbReadingPage extends ConsumerStatefulWidget {
  const EbReadingPage({super.key});

  @override
  ConsumerState<EbReadingPage> createState() => _EbReadingPageState();
}

class _EbReadingPageState extends ConsumerState<EbReadingPage> {
  final _units = TextEditingController();
  String? _room;

  @override
  void dispose() {
    _units.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pgId = currentWardenAssignment(ref)?.pgId;
    final readings = ref
        .watch(ebReadingsProvider)
        .where((reading) => reading.pgId == pgId)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('EB reading')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'மின் அளவு பதிவு',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const Text(
            'Room',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          RoomChoices(
            rooms: _assignedRooms(ref),
            selected: _room,
            onSelected: (room) => setState(() => _room = room),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _units,
            style: const TextStyle(fontSize: 22),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Units'),
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Save', onPressed: _save),
          const SizedBox(height: 20),
          for (final reading in readings) ...[
            Text(
              'Room ${reading.roomNumber} · ${reading.units} units',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              formatTime(reading.savedAt),
              style: const TextStyle(fontSize: 16, color: AppColors.text),
            ),
            Text('Status: ${reading.status.name}'),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  void _save() {
    final room = _room;
    final units = int.tryParse(_units.text.trim());
    final assignment = currentWardenAssignment(ref);
    if (room == null || units == null || units <= 0 || assignment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select an assigned room and enter valid units.'),
        ),
      );
      return;
    }
    ref
        .read(ebReadingsProvider.notifier)
        .save(
          roomNumber: room,
          units: units,
          pgId: assignment.pgId,
          submittedBy: assignment.phone,
        );
    _units.clear();
    setState(() => _room = null);
  }
}

class RoomChoices extends StatelessWidget {
  const RoomChoices({
    super.key,
    required this.rooms,
    required this.selected,
    required this.onSelected,
  });

  final List<Room> rooms;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final room in rooms)
          ChoiceChip(
            label: Text(room.number),
            selected: selected == room.number,
            showCheckmark: false,
            selectedColor: AppColors.primary,
            labelStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: selected == room.number ? Colors.white : AppColors.text,
            ),
            onSelected: (_) => onSelected(room.number),
          ),
      ],
    );
  }
}

List<Room> _assignedRooms(WidgetRef ref) {
  final pgId = currentWardenAssignment(ref)?.pgId;
  final rooms = [
    for (final room in ref.watch(roomsProvider))
      if (room.pgId == pgId) room,
  ]..sort((a, b) => a.number.compareTo(b.number));
  return rooms;
}

String _roomNumber(String bedId, List<Bed> beds, Map<String, Room> rooms) {
  final bed = beds.where((item) => item.id == bedId).firstOrNull;
  if (bed == null) {
    return bedId.substring(0, 3);
  }
  return rooms[bed.roomId]?.number ?? bedId.substring(0, 3);
}
