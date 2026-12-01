import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/core/widgets/section_header.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/booking_flow.dart';
import 'package:pgpulse/features/tenant/booking_quote.dart';
import 'package:pgpulse/features/tenant/explore_query.dart';

class PgDetailPage extends ConsumerStatefulWidget {
  const PgDetailPage({super.key, required this.pgId});

  final String pgId;

  @override
  ConsumerState<PgDetailPage> createState() => _PgDetailPageState();
}

class _PgDetailPageState extends ConsumerState<PgDetailPage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final listings = ref.watch(listingsProvider);
    final bookings = ref.watch(bookingsProvider);
    final saved = ref.watch(savedPgsProvider);
    final user = ref.watch(authProvider);
    final source = listings.where((pg) => pg.id == widget.pgId).firstOrNull;
    if (source == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.apartment_outlined,
          title: 'PG not found',
          message: 'This listing is no longer available.',
        ),
      );
    }

    final reserved = bookings
        .where(
          (booking) => booking.pgId == source.id && holdsListedBed(booking),
        )
        .length;
    final pg = source.copyWith(bedsAvailable: listedBeds(source, bookings));
    final openings = bedOpenings(
      pg: source,
      ownerBeds: source.id == AppConstants.ownerPgId
          ? ref.watch(ownerBedsProvider)
          : const [],
      tenants: ref.watch(tenantsProvider),
      rooms: ref.watch(roomsProvider),
      reservedNow: reserved,
    );
    final selected = openings.isEmpty
        ? 0
        : (_selected >= openings.length ? 0 : _selected);
    final requested = bookings.any(
      (booking) =>
          booking.pgId == pg.id &&
          booking.phone == user?.phone &&
          booking.status != BookingStatus.cancelled,
    );
    final gradient = _detailGradient(pg.name);
    final canBook = openings.isNotEmpty && !requested;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 248,
            backgroundColor: gradient.last,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: saved.contains(pg.id) ? 'Saved' : 'Save',
                onPressed: () =>
                    ref.read(savedPgsProvider.notifier).toggle(pg.id),
                icon: Icon(
                  saved.contains(pg.id)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: saved.contains(pg.id)
                      ? AppColors.accent
                      : Colors.white,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _GradientHeader(
                colors: gradient,
                verifiedOn: _verifiedOn(pg.id),
                onPlay: () => _showVideo(context),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  pg.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${pg.area} · ${pg.address}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatInr(pg.priceFrom)} / month',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 4),
                Text(pg.sharing.map((type) => type.cardLabel).join(' · ')),
                Text(pg.gender.label),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, size: 18, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text('${pg.rating} · ${pg.reviewCount} reviews'),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Amenities'),
                const SizedBox(height: 12),
                _AmenityGrid(pg: pg),
                const SizedBox(height: 24),
                const SectionHeader(title: 'House rules'),
                const SizedBox(height: 12),
                _HouseRules(deposit: pg.priceFrom),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Vacant beds'),
                const SizedBox(height: 12),
                if (openings.isEmpty)
                  const Text('No beds left in this PG.')
                else
                  for (var i = 0; i < openings.length; i++) ...[
                    _BedTile(
                      opening: openings[i],
                      selected: i == selected && canBook,
                      onTap: canBook
                          ? () => setState(() => _selected = i)
                          : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                if (requested) ...[
                  const SizedBox(height: 8),
                  const Text('You already have a booking here.'),
                ],
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: Colors.white,
        elevation: 8,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatInr(pg.priceFrom),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'per month',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: 'Book Bed',
                    onPressed: canBook
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => BookingFlowPage(
                                  pg: pg,
                                  opening: openings[selected],
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showVideo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verified video'),
        content: const Text(
          'This is a placeholder. The verified walkthrough will play here.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _GradientHeader extends StatelessWidget {
  const _GradientHeader({
    required this.colors,
    required this.verifiedOn,
    required this.onPlay,
  });

  final List<Color> colors;
  final DateTime verifiedOn;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPlay,
                  child: const SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.primaryDark,
                      size: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Verified video',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Verified by PGPulse on ${formatDate(verifiedOn)}',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmenityGrid extends StatelessWidget {
  const _AmenityGrid({required this.pg});

  final Pg pg;

  @override
  Widget build(BuildContext context) {
    final items = amenityItems(pg);
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [
        for (final item in items)
          Opacity(
            opacity: item.available ? 1 : 0.4,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: AppDecorations.card,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.icon, color: AppColors.primary),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.text),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class AmenityItem {
  const AmenityItem(this.icon, this.label, this.available);

  final IconData icon;
  final String label;
  final bool available;
}

List<AmenityItem> amenityItems(Pg pg) {
  bool has(bool Function(String value) test) {
    return pg.amenities.any((item) => test(item.toLowerCase()));
  }

  return [
    AmenityItem(
      Icons.wifi,
      'Wi-Fi',
      has((value) => value.contains('wi-fi') || value.contains('wifi')),
    ),
    AmenityItem(
      Icons.water_drop_outlined,
      'RO water',
      has((value) => value.contains('ro')),
    ),
    AmenityItem(
      Icons.local_laundry_service_outlined,
      'Washing machine',
      has((value) => value.contains('laundry') || value.contains('wash')),
    ),
    AmenityItem(
      Icons.bolt_outlined,
      'Power backup',
      has((value) => value.contains('power')),
    ),
    AmenityItem(
      Icons.videocam_outlined,
      'CCTV',
      has((value) => value.contains('cctv')),
    ),
    AmenityItem(
      Icons.restaurant_menu_outlined,
      'Food menu',
      pg.food ||
          has((value) => value.contains('meal') || value.contains('food')),
    ),
  ];
}

class _HouseRules extends StatelessWidget {
  const _HouseRules({required this.deposit});

  final int deposit;

  @override
  Widget build(BuildContext context) {
    const rules = [
      (Icons.schedule_outlined, 'Gate timing', 'Closes at 10:30 pm'),
      (Icons.groups_outlined, 'Visitors', 'Lobby visits until 8:00 pm'),
      (Icons.event_busy_outlined, 'Notice period', '30 days'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        children: [
          for (final rule in rules) ...[
            _RuleRow(icon: rule.$1, title: rule.$2, detail: rule.$3),
            const SizedBox(height: 12),
          ],
          _RuleRow(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Deposit',
            detail: '${formatInr(deposit)} · one month rent',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(detail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({
    required this.opening,
    required this.selected,
    required this.onTap,
  });

  final BedOpening opening;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final from = opening.availableFrom;
    final label = opening.availableNowOn(today)
        ? 'Available now'
        : 'Available from ${formatMonthDay(from!)}';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bed ${opening.code}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(opening.sharing.cardLabel),
                  ],
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: opening.availableNowOn(today)
                      ? AppColors.paid
                      : AppColors.due,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

DateTime _verifiedOn(String id) {
  final day = 4 + ((id.hashCode & 0x7fffffff) % 24);
  return DateTime(2026, 10, day);
}

List<Color> _detailGradient(String name) {
  const gradients = <List<Color>>[
    [Color(0xFF0F766E), Color(0xFF115E59)],
    [Color(0xFF0E7490), Color(0xFF155E75)],
    [Color(0xFFB45309), Color(0xFF92400E)],
    [Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
  ];
  return gradients[(name.hashCode & 0x7fffffff) % gradients.length];
}
