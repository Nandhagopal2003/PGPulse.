import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/models/bed.dart';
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
    final readings = [
      for (final reading in ref.watch(ebReadingsProvider))
        if (reading.pgId == staff?.pgId) reading,
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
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
        const SizedBox(height: 16),
        Text(
          pgName,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
            height: 1.2,
          ),
        ),
        if (pg != null) ...[
          const SizedBox(height: 4),
          Text(
            '${pg.area} · ${pg.address}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.text,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Today · ${formatDate(today)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 20),
        const _SectionTitle('Recent EB readings', 'மின் அளவுகள்'),
        const SizedBox(height: 8),
        if (readings.isEmpty)
          const _EmptyLine('No meter readings yet')
        else
          for (final reading in readings.take(3)) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.text, width: 1.2),
              ),
              child: Text(
                'Room ${reading.roomNumber} · ${reading.units} units · ${reading.status.name}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 12),
        const _SectionTitle('Check-ins', 'நுழைவு'),
        const SizedBox(height: 8),
        if (checkIns.isEmpty)
          const _EmptyLine('No check-ins today')
        else
          for (final event in checkIns) ...[
            _MoveTile(event: event),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 12),
        const _SectionTitle('Check-outs', 'வெளியேற்றம்'),
        const SizedBox(height: 8),
        if (checkOuts.isEmpty)
          const _EmptyLine('No check-outs today')
        else
          for (final event in checkOuts) ...[
            _MoveTile(event: event),
            const SizedBox(height: 8),
          ],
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.english, this.tamil);

  final String english;
  final String tamil;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$english · $tamil',
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, color: AppColors.text),
    );
  }
}

class _MoveTile extends StatelessWidget {
  const _MoveTile({required this.event});

  final GateEvent event;

  @override
  Widget build(BuildContext context) {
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
            event.personName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Room ${event.roomNumber} · ${formatTime(event.at)}',
            style: const TextStyle(fontSize: 18, color: AppColors.text),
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
