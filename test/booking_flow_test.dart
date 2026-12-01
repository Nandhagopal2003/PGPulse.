import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/booking_quote.dart';
import 'package:pgpulse/features/tenant/pg_detail_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('20 and 30 day stays price rent, deposit and platform fee', () {
    final checkIn = DateTime(2026, 12, 1);
    final month = stayQuote(
      monthlyRent: 6000,
      checkIn: checkIn,
      checkOut: DateTime(2026, 12, 31),
    );
    expect(month, isNotNull);
    expect(month!.days, 30);
    expect(month.rent, 6000);
    expect(month.deposit, 6000);
    expect(month.platformFee, 500);
    expect(month.total, 12500);

    final shortStay = stayQuote(
      monthlyRent: 6000,
      checkIn: checkIn,
      checkOut: checkoutFor(checkIn, 20),
    );
    expect(shortStay!.days, 20);
    expect(shortStay.rent, 4000);
    expect(shortStay.deposit, 6000);
    expect(shortStay.total, 10500);

    expect(
      stayQuote(
        monthlyRent: 6000,
        checkIn: checkIn,
        checkOut: checkoutFor(checkIn, 15),
      ),
      isNull,
    );
    expect(newBookingId(DateTime(2026, 12, 1)), startsWith('PGP-'));
  });

  test('vacant beds are available now and a later bed opens on Dec 1', () {
    final guindy = MockData.listings.where((pg) => pg.id == 'pg_guindy').single;
    final openings = bedOpenings(
      pg: guindy,
      ownerBeds: const [],
      tenants: const [],
      rooms: const [],
      reservedNow: 0,
      today: DateTime(2026, 11, 30),
    );
    expect(openings.map((bed) => bed.availableFrom), [
      null,
      DateTime(2026, 12, 1),
    ]);

    final owner = bedOpenings(
      pg: MockData.ownerPg,
      ownerBeds: MockData.beds,
      tenants: MockData.tenants,
      rooms: MockData.rooms,
      reservedNow: 0,
      today: DateTime(2026, 11, 30),
    );
    expect(owner.where((bed) => bed.availableFrom == null).length, 5);
    expect(
      owner.map((bed) => bed.availableFrom).whereType<DateTime>(),
      containsAll([
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 15),
        DateTime(2026, 12, 20),
      ]),
    );
  });

  testWidgets('detail page books a bed through mock UPI', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      SessionKeys.phone: '9000000002',
      SessionKeys.name: 'Arun',
      SessionKeys.role: 'tenant',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PgDetailPage(pgId: 'pg_guindy'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verified video'), findsOneWidget);
    expect(find.textContaining('Verified by PGPulse on'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('RO water'), findsOneWidget);
    expect(find.text('Washing machine'), findsOneWidget);
    expect(find.text('Power backup'), findsOneWidget);
    expect(find.text('CCTV'), findsOneWidget);
    expect(find.text('Food menu'), findsOneWidget);
    expect(find.text('Book Bed'), findsOneWidget);

    expect(find.text('Gate timing'), findsOneWidget);
    expect(find.text('Visitors'), findsOneWidget);
    expect(find.text('Notice period'), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('Available now'), findsOneWidget);
    expect(find.text('Available from Dec 1'), findsOneWidget);

    await tester.tap(find.text('Book Bed'));
    await tester.pumpAndSettle();

    expect(find.text('Check-in and check-out'), findsOneWidget);
    expect(find.text('20 days'), findsOneWidget);
    expect(find.text('30 days'), findsOneWidget);
    expect(find.text('Platform fee'), findsOneWidget);
    expect(find.text(formatInr(AppConstants.platformFee)), findsOneWidget);

    await tester.tap(find.text('20 days'));
    await tester.pumpAndSettle();
    expect(find.text('Rent · 20 days'), findsOneWidget);

    await tester.tap(find.text('Continue to pay'));
    await tester.pumpAndSettle();
    expect(find.text('GPay'), findsOneWidget);
    expect(find.text('PhonePe'), findsOneWidget);
    expect(find.text('Paytm'), findsOneWidget);

    await tester.tap(find.text('PhonePe'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Pay ₹'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.textContaining('PGP-'), findsOneWidget);
    expect(find.text('Go to My Stay'), findsOneWidget);
    expect(find.text('Bed booked'), findsOneWidget);
  });
}
