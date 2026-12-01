import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/stat_card.dart';
import 'package:pgpulse/data/models/bed.dart';
import 'package:pgpulse/data/models/enums.dart';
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
    final pg = ref.watch(ownerPgProvider);
    final beds = ref.watch(ownerBedsProvider);
    final rooms = ref
        .watch(roomsProvider)
        .where((room) => room.floor == _floor);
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
          _FloorTabs(
            selected: _floor,
            onChanged: (floor) => setState(() => _floor = floor),
          ),
          const SizedBox(height: 16),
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
                ),
                const SizedBox(height: 16),
              ],
            ],
          ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.03, end: 0),
        ],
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
  const _FloorTabs({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var floor = 1; floor <= 3; floor++) ...[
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
  const _RoomCard({required this.room, required this.beds});

  final Room room;
  final List<Bed> beds;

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
