import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/tenant/explore_page.dart';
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

  test('Wi-Fi availability filters distinguish available and unavailable', () {
    final wifiPg = MockData.listings.first.copyWith(amenities: const ['Wi-Fi']);
    final noWifiPg = MockData.listings.last.copyWith(amenities: const []);
    expect(const ExploreQuery(wifiAvailable: true).matches(wifiPg), isTrue);
    expect(const ExploreQuery(wifiAvailable: false).matches(noWifiPg), isTrue);
    expect(const ExploreQuery(wifiAvailable: false).matches(wifiPg), isFalse);
    expect(const ExploreQuery(wifiAvailable: true).matches(noWifiPg), isFalse);
  });

  test('furnishing filter distinguishes fully and semi-furnished listings', () {
    final fullyFurnishedPg = MockData.listings.first.copyWith(
      amenities: const ['Fully Furnished'],
    );
    final semiFurnishedPg = MockData.listings.last.copyWith(
      amenities: const ['Semi-Furnished'],
    );
    const fullyFurnished = ExploreQuery(
      furnishing: FurnishingPreference.fullyFurnished,
    );
    const semiFurnished = ExploreQuery(
      furnishing: FurnishingPreference.semiFurnished,
    );
    expect(fullyFurnished.matches(fullyFurnishedPg), isTrue);
    expect(fullyFurnished.matches(semiFurnishedPg), isFalse);
    expect(semiFurnished.matches(semiFurnishedPg), isTrue);
    expect(semiFurnished.matches(fullyFurnishedPg), isFalse);
  });

  test('reset clears Wi-Fi and furnishing filters', () {
    const query = ExploreQuery(
      wifiAvailable: false,
      furnishing: FurnishingPreference.fullyFurnished,
    );
    final cleared = query.clearedSheet();
    expect(cleared.wifiAvailable, isNull);
    expect(cleared.furnishing, isNull);
  });

  testWidgets('filter sheet applies Wi-Fi and furnishing selections', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ExplorePage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Furnishing'), findsOneWidget);
    expect(find.text('Fully Furnished'), findsOneWidget);
    expect(find.text('Semi-Furnished'), findsOneWidget);

    await tester.tap(find.text('Available'));
    await tester.ensureVisible(find.text('Semi-Furnished'));
    await tester.tap(find.text('Semi-Furnished'));
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final filters = container.read(exploreAmenityFiltersProvider);
    expect(filters.wifiAvailable, isTrue);
    expect(filters.furnishing, FurnishingPreference.semiFurnished);
  });
}
