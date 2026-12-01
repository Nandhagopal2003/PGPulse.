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

  bool get hasSheetFilters =>
      minBudget != minLimit ||
      maxBudget != maxLimit ||
      sharing.isNotEmpty ||
      ac != null ||
      food != null ||
      gender != null;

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
