import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_style.dart';

class WardenRoomsPage extends ConsumerWidget {
  const WardenRoomsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = {
      for (final task in ref.watch(roomTasksProvider)) task.roomId: task,
    };
    final rooms = [
      for (final room in ref.watch(roomsProvider))
        if (room.pgId == AppConstants.ownerPgId) room,
    ]..sort((a, b) => a.number.compareTo(b.number));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const LimitedAccessNote(),
        const SizedBox(height: 16),
        const Text(
          'Rooms',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (final room in rooms) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.text, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Room ${room.number}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Floor ${room.floor}',
                  style: const TextStyle(fontSize: 16, color: AppColors.text),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Cleaned\nசுத்தம்',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  value: tasks[room.id]?.cleaned ?? false,
                  activeColor: AppColors.paid,
                  onChanged: (value) {
                    ref
                        .read(roomTasksProvider.notifier)
                        .setCleaned(room.id, value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Needs repair\nபழுது',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  value: tasks[room.id]?.needsRepair ?? false,
                  activeColor: AppColors.due,
                  onChanged: (value) {
                    ref
                        .read(roomTasksProvider.notifier)
                        .setRepair(room.id, value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
