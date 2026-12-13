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

  bool get hasSheetFilters =>
      minBudget != minLimit ||
      maxBudget != maxLimit ||
      sharing.isNotEmpty ||
      ac != null ||
      food != null ||
      gender != null ||
      sort != ExploreSort.recommended;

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
    return true;
  }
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
