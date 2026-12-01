import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/tenant/explore_query.dart';

void main() {
  test('explore filters by area, sharing, food and budget', () {
    final listings = MockData.listings;
    final guindy = const ExploreQuery(area: 'Guindy');
    expect(listings.where(guindy.matches).map((pg) => pg.name), [
      'Guindy Gate PG',
    ]);

    final fourSharing = const ExploreQuery(sharing: {SharingType.four});
    expect(listings.where(fourSharing.matches).single.area, 'OMR');

    final noFood = const ExploreQuery(food: false);
    expect(listings.where(noFood.matches).single.name, 'Guindy Gate PG');

    final women = const ExploreQuery(gender: PgGender.women);
    expect(listings.where(women.matches).length, 2);

    final tight = const ExploreQuery(maxBudget: 5000);
    expect(listings.where(tight.matches), isEmpty);

    expect(bedsAvailableLabel(2), '2 beds available');
    expect(bedsAvailableLabel(1), '1 bed available');
  });
}
