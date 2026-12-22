import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';

class ExploreQuery {
  const ExploreQuery({
    this.query = '',
    this.area,
    this.minBudget = minLimit,
    this.maxBudget = maxLimit,
    this.sharing = const {},
    this.ac,
    this.food,
    this.gender,
    this.sort = ExploreSort.recommended,
    this.wifiAvailable,
    this.furnishing,
  });

  static const minLimit = 4000;
  static const maxLimit = 15000;

  final String query;
  final String? area;
  final int minBudget;
  final int maxBudget;
  final Set<SharingType> sharing;
  final bool? ac;
  final bool? food;
  final PgGender? gender;
  final ExploreSort sort;
  final bool? wifiAvailable;
  final FurnishingPreference? furnishing;

  bool get hasSheetFilters =>
      minBudget != minLimit ||
      maxBudget != maxLimit ||
      sharing.isNotEmpty ||
      ac != null ||
      food != null ||
      gender != null ||
      sort != ExploreSort.recommended ||
      wifiAvailable != null ||
      furnishing != null;

  ExploreQuery copyWith({
    String? query,
    String? area,
    bool clearArea = false,
    int? minBudget,
    int? maxBudget,
    Set<SharingType>? sharing,
    bool? ac,
    bool clearAc = false,
    bool? food,
    bool clearFood = false,
    PgGender? gender,
    bool clearGender = false,
    ExploreSort? sort,
    bool? wifiAvailable,
    bool clearWifiAvailable = false,
    FurnishingPreference? furnishing,
    bool clearFurnishing = false,
  }) {
    return ExploreQuery(
      query: query ?? this.query,
      area: clearArea ? null : (area ?? this.area),
      minBudget: minBudget ?? this.minBudget,
      maxBudget: maxBudget ?? this.maxBudget,
      sharing: sharing ?? this.sharing,
      ac: clearAc ? null : (ac ?? this.ac),
      food: clearFood ? null : (food ?? this.food),
      gender: clearGender ? null : (gender ?? this.gender),
      sort: sort ?? this.sort,
      wifiAvailable: clearWifiAvailable
          ? null
          : (wifiAvailable ?? this.wifiAvailable),
      furnishing: clearFurnishing ? null : (furnishing ?? this.furnishing),
    );
  }

  ExploreQuery clearedSheet() {
    return ExploreQuery(query: query, area: area);
  }

  bool matches(Pg pg) {
    final needle = query.trim().toLowerCase();
    if (needle.isNotEmpty) {
      final haystack = '${pg.name} ${pg.area} ${pg.address}'.toLowerCase();
      if (!haystack.contains(needle)) {
        return false;
      }
    }

    if (area != null && pg.area != area) {
      return false;
    }
    if (pg.priceFrom < minBudget || pg.priceFrom > maxBudget) {
      return false;
    }
    if (sharing.isNotEmpty && !pg.sharing.any(sharing.contains)) {
      return false;
    }
    if (ac != null && pg.ac != ac) {
      return false;
    }
    if (food != null && pg.food != food) {
      return false;
    }
    if (gender != null && pg.gender != gender) {
      return false;
    }
    if (wifiAvailable != null && pgHasWifi(pg) != wifiAvailable) {
      return false;
    }
    final selectedFurnishing = furnishing;
    if (selectedFurnishing != null &&
        !pgHasFurnishing(pg, selectedFurnishing)) {
      return false;
    }
    return true;
  }
}

bool pgHasWifi(Pg pg) => pg.amenities.any((item) {
  final normalized = item.toLowerCase();
  return normalized.contains('wi-fi') || normalized.contains('wifi');
});

bool pgIsFurnished(Pg pg) => pg.amenities.any((item) {
  final normalized = item.toLowerCase();
  return normalized.contains('furnished') || normalized.contains('furniture');
});

enum FurnishingPreference { fullyFurnished, semiFurnished }

extension FurnishingPreferenceX on FurnishingPreference {
  String get label => switch (this) {
    FurnishingPreference.fullyFurnished => 'Fully Furnished',
    FurnishingPreference.semiFurnished => 'Semi-Furnished',
  };
}

bool pgHasFurnishing(Pg pg, FurnishingPreference furnishing) =>
    pg.amenities.any((item) {
      final normalized = item.toLowerCase().replaceAll('-', ' ');
      return switch (furnishing) {
        FurnishingPreference.fullyFurnished => normalized.contains(
          'fully furnished',
        ),
        FurnishingPreference.semiFurnished => normalized.contains(
          'semi furnished',
        ),
      };
    });

class ExploreAmenityFilters {
  const ExploreAmenityFilters({this.wifiAvailable, this.furnishing});

  final bool? wifiAvailable;
  final FurnishingPreference? furnishing;
}

final exploreAmenityFiltersProvider =
    NotifierProvider<ExploreAmenityFiltersNotifier, ExploreAmenityFilters>(
      ExploreAmenityFiltersNotifier.new,
    );

class ExploreAmenityFiltersNotifier extends Notifier<ExploreAmenityFilters> {
  @override
  ExploreAmenityFilters build() => const ExploreAmenityFilters();

  void setFilters(ExploreQuery query) => state = ExploreAmenityFilters(
    wifiAvailable: query.wifiAvailable,
    furnishing: query.furnishing,
  );
}

enum ExploreSort { recommended, rentLow, rentHigh, name }

extension ExploreSortX on ExploreSort {
  String get label => switch (this) {
    ExploreSort.recommended => 'Recommended',
    ExploreSort.rentLow => 'Rent: low to high',
    ExploreSort.rentHigh => 'Rent: high to low',
    ExploreSort.name => 'Name',
  };

  int compare(Pg first, Pg second) => switch (this) {
    ExploreSort.recommended => 0,
    ExploreSort.rentLow => first.priceFrom.compareTo(second.priceFrom),
    ExploreSort.rentHigh => second.priceFrom.compareTo(first.priceFrom),
    ExploreSort.name => first.name.compareTo(second.name),
  };
}

bool holdsListedBed(Booking booking) {
  final paidHere =
      booking.id.startsWith('live_') || booking.id.startsWith('PGP-');
  return paidHere && booking.status != BookingStatus.cancelled;
}

int listedBeds(Pg pg, List<Booking> bookings) {
  final taken = bookings
      .where((booking) => booking.pgId == pg.id && holdsListedBed(booking))
      .length;
  final left = pg.bedsAvailable - taken;
  return left < 0 ? 0 : left;
}

String bedsAvailableLabel(int count) {
  return count == 1 ? '1 bed available' : '$count beds available';
}
