import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/tenant/explore_query.dart';
import 'package:pgpulse/features/tenant/pg_detail_page.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';

const exploreAreas = ['Ambattur', 'OMR', 'Thoraipakkam', 'Tambaram', 'Guindy'];

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _search = TextEditingController();
  ExploreQuery _query = const ExploreQuery();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(exploreAreaProvider, (previous, next) {
      if (previous == next) return;
      setState(() {
        _query = _query.copyWith(area: next, clearArea: next == null);
      });
    });
    final amenityFilters = ref.watch(exploreAmenityFiltersProvider);
    final query = _query.copyWith(
      wifiAvailable: amenityFilters.wifiAvailable,
      clearWifiAvailable: amenityFilters.wifiAvailable == null,
      furnishing: amenityFilters.furnishing,
      clearFurnishing: amenityFilters.furnishing == null,
    );
    final saved = ref.watch(savedPgsProvider);
    final bookings = ref.watch(bookingsProvider);
    final listings = [
      for (final pg in ref.watch(listingsProvider))
        pg.copyWith(bedsAvailable: listedBeds(pg, bookings)),
    ].where(query.matches).toList()..sort(query.sort.compare);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Find a PG in Chennai',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search PG or area',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() => _query = _query.copyWith(query: value));
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Filters',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF1C1403),
              ),
              onPressed: _openFilters,
              icon: Icon(
                Icons.tune,
                color: query.hasSheetFilters ? AppColors.primary : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: exploreAreas.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final area = exploreAreas[index];
              final selected = _query.area == area;
              return ChoiceChip(
                label: Text(area),
                selected: selected,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) {
                  ref
                      .read(exploreAreaProvider.notifier)
                      .select(selected ? null : area);
                  setState(() {
                    _query = _query.copyWith(area: area, clearArea: selected);
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (listings.isEmpty)
          const EmptyState(
            icon: Icons.search_off,
            title: 'No PGs match',
            message: 'Try another area, budget, or reset the filters.',
          )
        else
          for (final (index, pg) in listings.indexed) ...[
            PgCard(
              pg: pg,
              showPgImage: index == 0,
              saved: saved.contains(pg.id),
              onSave: () => ref.read(savedPgsProvider.notifier).toggle(pg.id),
              onOpen: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PgDetailPage(pgId: pg.id),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
      ],
    );
  }

  Future<void> _openFilters() async {
    final next = await showModalBottomSheet<ExploreQuery>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _FilterSheet(
        initial: _query.copyWith(
          wifiAvailable: ref.read(exploreAmenityFiltersProvider).wifiAvailable,
          clearWifiAvailable:
              ref.read(exploreAmenityFiltersProvider).wifiAvailable == null,
          furnishing: ref.read(exploreAmenityFiltersProvider).furnishing,
          clearFurnishing:
              ref.read(exploreAmenityFiltersProvider).furnishing == null,
        ),
      ),
    );
    if (next != null) {
      setState(() => _query = next);
      ref.read(exploreAmenityFiltersProvider.notifier).setFilters(next);
    }
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final ExploreQuery initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ExploreQuery _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.86,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                Text('Filters', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                Text('Sort', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                DropdownButtonFormField<ExploreSort>(
                  value: _draft.sort,
                  decoration: const InputDecoration(),
                  items: [
                    for (final sort in ExploreSort.values)
                      DropdownMenuItem(value: sort, child: Text(sort.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _draft = _draft.copyWith(sort: value));
                    }
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  '${formatInr(_draft.minBudget)} – ${formatInr(_draft.maxBudget)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                RangeSlider(
                  min: ExploreQuery.minLimit.toDouble(),
                  max: ExploreQuery.maxLimit.toDouble(),
                  divisions: 22,
                  values: RangeValues(
                    _draft.minBudget.toDouble(),
                    _draft.maxBudget.toDouble(),
                  ),
                  labels: RangeLabels(
                    formatInr(_draft.minBudget),
                    formatInr(_draft.maxBudget),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        minBudget: value.start.round(),
                        maxBudget: value.end.round(),
                      );
                    });
                  },
                ),
                const SizedBox(height: 8),
                Text('Sharing', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final type in SharingType.values)
                      FilterChip(
                        label: Text(type.chipLabel),
                        selected: _draft.sharing.contains(type),
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _draft.sharing.contains(type)
                              ? Colors.white
                              : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          setState(() {
                            final next = {..._draft.sharing};
                            if (selected) {
                              next.add(type);
                            } else {
                              next.remove(type);
                            }
                            _draft = _draft.copyWith(sharing: next);
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _ChoiceRow<bool>(
                  title: 'AC',
                  value: _draft.ac,
                  options: const [
                    (null, 'Any'),
                    (true, 'AC'),
                    (false, 'Non-AC'),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        ac: value,
                        clearAc: value == null,
                      );
                    });
                  },
                ),
                const SizedBox(height: 16),
                _ChoiceRow<bool>(
                  title: 'Food',
                  value: _draft.food,
                  options: const [
                    (null, 'Any'),
                    (true, 'Food'),
                    (false, 'No food'),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        food: value,
                        clearFood: value == null,
                      );
                    });
                  },
                ),
                const SizedBox(height: 16),
                _ChoiceRow<PgGender>(
                  title: 'Gender',
                  value: _draft.gender,
                  options: const [
                    (null, 'Any'),
                    (PgGender.men, 'Men'),
                    (PgGender.women, 'Women'),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        gender: value,
                        clearGender: value == null,
                      );
                    });
                  },
                ),
                const SizedBox(height: 16),
                _ChoiceRow<bool>(
                  title: 'Wi-Fi',
                  value: _draft.wifiAvailable,
                  options: const [
                    (null, 'Any'),
                    (true, 'Available'),
                    (false, 'Not Available'),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        wifiAvailable: value,
                        clearWifiAvailable: value == null,
                      );
                    });
                  },
                ),
                const SizedBox(height: 16),
                _ChoiceRow<FurnishingPreference>(
                  title: 'Furnishing',
                  value: _draft.furnishing,
                  options: const [
                    (null, 'Any'),
                    (FurnishingPreference.fullyFurnished, 'Fully Furnished'),
                    (FurnishingPreference.semiFurnished, 'Semi-Furnished'),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _draft = _draft.copyWith(
                        furnishing: value,
                        clearFurnishing: value == null,
                      );
                    });
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _draft = _draft.clearedSheet()),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_draft),
                    child: const Text('Apply'),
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

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final T? value;
  final List<(T?, String)> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(option.$2),
                selected: value == option.$1,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: value == option.$1 ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onChanged(option.$1),
              ),
          ],
        ),
      ],
    );
  }
}

class PgCard extends StatelessWidget {
  const PgCard({
    super.key,
    required this.pg,
    this.showPgImage = false,
    required this.saved,
    required this.onSave,
    required this.onOpen,
    this.compact = false,
  });

  final Pg pg;
  final bool showPgImage;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onOpen;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final gradient =
        _gradients[(pg.name.hashCode & 0x7fffffff) % _gradients.length];
    final sharing = pg.sharing.map((type) => type.cardLabel).join(' · ');
    return Container(
      decoration: AppDecorations.card,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Container(
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: gradient,
                    ),
                  ),
                  child: Stack(
                    children: [
                      if (showPgImage)
                        Center(
                          child: Image.asset(
                            'assets/brand/PGPulse_app_icon_512.png',
                            width: 72,
                            height: 72,
                            fit: BoxFit.contain,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _VerifiedBadge(),
                            const Spacer(),
                            IconButton(
                              tooltip: saved ? 'Saved' : 'Save',
                              onPressed: onSave,
                              icon: Icon(
                                saved ? Icons.favorite : Icons.favorite_border,
                                color: saved ? AppColors.vacant : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pg.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(pg.area, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Text(
                      '${formatInr(pg.priceFrom)} / month',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        sharing,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        bedsAvailableLabel(pg.bedsAvailable),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pg.distanceLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pg.rating} (${pg.reviewCount})',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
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

const _gradients = <List<Color>>[
  [Color(0xFF0F766E), Color(0xFF115E59)],
  [Color(0xFF0E7490), Color(0xFF155E75)],
  [Color(0xFFB45309), Color(0xFF92400E)],
  [Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
  [Color(0xFF7C3AED), Color(0xFF5B21B6)],
  [Color(0xFFBE123C), Color(0xFF9F1239)],
];
