import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/warden/warden_models.dart';
import 'package:pgpulse/features/warden/warden_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('today list keeps only that day’s arrivals and departures', () {
    final today = DateTime(2026, 12, 1, 9);
    final events = [
      GateEvent(
        id: 'in',
        personName: 'Ravi',
        roomNumber: '104',
        at: today,
        arriving: true,
      ),
      GateEvent(
        id: 'old',
        personName: 'Old',
        roomNumber: '101',
        at: DateTime(2026, 11, 30, 9),
        arriving: true,
      ),
      GateEvent(
        id: 'out',
        personName: 'Selva',
        roomNumber: '204',
        at: DateTime(2026, 12, 1, 11),
        arriving: false,
      ),
    ];

    expect(
      gateEventsOn(
        events,
        today,
        arriving: true,
      ).map((event) => event.personName),
      ['Ravi'],
    );
    expect(
      gateEventsOn(events, today, arriving: false).single.personName,
      'Selva',
    );
  });

  testWidgets('warden home is large, bilingual, and hides money', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      SessionKeys.phone: '9000000003',
      SessionKeys.name: 'Kumar',
      SessionKeys.role: 'warden',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(theme: AppTheme.light, home: const WardenShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Sri Balaji Men's PG"), findsOneWidget);
    expect(find.textContaining('Demo-only Warden access'), findsOneWidget);
    expect(find.text('Check-in tenant'), findsOneWidget);
    expect(find.text('குடியிருப்பாளர் நுழைவு'), findsOneWidget);
    expect(find.text('Check-out tenant'), findsOneWidget);
    expect(find.text('Add visitor'), findsOneWidget);
    expect(find.text('Enter EB reading'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text('Selva'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
    expect(find.textContaining('UPI'), findsNothing);
    expect(find.textContaining('Profit'), findsNothing);

    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    expect(find.text('Wi-Fi down'), findsOneWidget);
    expect(find.text('Room 101'), findsWidgets);
    expect(find.text('Call tenant'), findsWidgets);

    await tester.tap(find.text('Resolved').first);
    await tester.pumpAndSettle();
    expect(find.text('Resolved'), findsWidgets);

    await tester.tap(find.text('Rooms'));
    await tester.pumpAndSettle();
    expect(find.text('Cleaned\nசுத்தம்'), findsWidgets);
    expect(find.text('Needs repair\nபழுது'), findsWidgets);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Kumar'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
    expect(find.textContaining('UPI'), findsNothing);
  });
}
