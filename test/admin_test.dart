import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('admin approves a PG and it becomes visible in tenant Explore', (
    tester,
  ) async {
    await _setPhoneSize(tester);
    final prefs = await _emptyPreferences();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _loginAs(tester, 'Nandha');

    expect(find.text('Malar Residency'), findsOneWidget);
    expect(find.text('Owner: Meenakshi · Porur'), findsOneWidget);
    expect(find.text('TNEB bill submitted'), findsOneWidget);
    expect(find.text('ID check pending'), findsOneWidget);
    expect(find.text('Property video preview'), findsOneWidget);
    expect(find.textContaining('24 beds'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Queue is clear'), findsOneWidget);

    await tester.tap(find.text('PGs').last);
    await tester.pumpAndSettle();
    expect(find.text('All PGs'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Malar Residency'), 300);
    expect(find.text('Malar Residency'), findsOneWidget);
    expect(find.text('Live'), findsWidgets);

    await _logout(tester);
    await _loginAs(tester, 'Arun');
    await tester.tap(find.text('Explore').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Malar');
    await tester.pumpAndSettle();
    expect(find.text('Malar Residency'), findsOneWidget);
    expect(find.text('Porur'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin rejection requires and records a reason', (tester) async {
    await _setPhoneSize(tester);
    final prefs = await _emptyPreferences();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _loginAs(tester, 'Nandha');

    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    final rejectButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Reject PG'),
    );
    expect(rejectButton.onPressed, isNull);

    await tester.enterText(
      find.byType(TextField).last,
      'Please upload a valid owner ID.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reject PG'));
    await tester.pumpAndSettle();
    expect(find.text('Queue is clear'), findsOneWidget);

    await tester.tap(find.text('PGs').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Malar Residency'), 300);
    expect(find.text('Rejected'), findsOneWidget);
    expect(
      find.text('Reason: Please upload a valid owner ID.'),
      findsOneWidget,
    );
  });

  testWidgets('all roles can navigate at 360dp, log out and sign in again', (
    tester,
  ) async {
    await _setPhoneSize(tester);
    final prefs = await _emptyPreferences();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    const accounts = {
      'Ramesh': ['Beds', 'Rent & EB', 'Tenants', 'Profile'],
      'Arun': ['Home', 'Explore', 'My Stay', 'Support'],
      'Kumar': ['Today', 'Complaints', 'Rooms', 'Profile'],
      'Nandha': ['Queue', 'PGs', 'Revenue', 'Profile'],
    };

    for (final entry in accounts.entries) {
      await _loginAs(tester, entry.key);
      for (final tab in entry.value) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${entry.key}: $tab');
      }

      await _logout(tester);
      await _loginAs(tester, entry.key);
      expect(find.text('PGPulse'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _logout(tester);
    }
  });
}

Future<void> _setPhoneSize(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<SharedPreferences> _emptyPreferences() async {
  SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
  return SharedPreferences.getInstance();
}

Future<void> _loginAs(WidgetTester tester, String name) async {
  final account = find.text(name);
  if (account.evaluate().isEmpty) {
    await tester.tap(find.text('Try a demo'));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(account);
  await tester.tap(account);
  await tester.pumpAndSettle();
}

Future<void> _logout(WidgetTester tester) async {
  final profileMenu = find.byTooltip('Profile menu');
  if (profileMenu.evaluate().isNotEmpty) {
    await tester.tap(profileMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
  } else {
    await tester.tap(find.byTooltip('Log out').first);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.widgetWithText(TextButton, 'Log out'));
  await tester.pumpAndSettle();
}
