import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('welcome screen is shown when logged out', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PGPulse'), findsWidgets);
    expect(find.text('Sign in with phone'), findsOneWidget);
    expect(find.text('Try a demo'), findsOneWidget);
  });

  testWidgets('public sign-up offers tenant and owner only', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in with phone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('I am looking for a PG'), findsOneWidget);
    expect(find.text('I own or manage a PG'), findsOneWidget);
    expect(find.text('Warden'), findsNothing);
    expect(find.text('Admin'), findsNothing);
  });

  test('public demo lookup excludes internal roles', () {
    expect(demoAccountFor('9000000003'), isNull);
    expect(demoAccountFor('9000000004'), isNull);
    expect(
      demoAccountsFor(includeInternal: false).map((account) => account.role),
      containsAll([UserRole.tenant, UserRole.owner]),
    );
  });

  testWidgets('demo login opens the owner shell and logout returns', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Try a demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramesh'));
    await tester.pumpAndSettle();

    expect(prefs.getString(SessionKeys.phone), '9000000001');
    expect(find.text('Hello, Ramesh'), findsOneWidget);
    expect(find.text('Admin Verified'), findsOneWidget);
    expect(
      find.text('5 beds are vacant and visible to tenants'),
      findsOneWidget,
    );
    expect(find.text('Rent & EB'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Rent & EB'));
    await tester.pumpAndSettle();

    expect(find.text('Collected'), findsOneWidget);
    expect(find.text('Send to all pending'), findsOneWidget);
    expect(find.text('EB calculator'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Arun wants to extend'),
      400,
    );
    expect(find.textContaining('Arun wants to extend'), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in with phone'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), isNull);
  });

  testWidgets('legacy demo session is cleared and welcome is shown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      SessionKeys.phone: '9000000002',
      SessionKeys.name: 'Arun',
      SessionKeys.role: 'tenant',
    });
    final prefs = await SharedPreferences.getInstance();
    await clearPersistedDemoSession(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in with phone'), findsOneWidget);
    expect(find.text('Hello, Arun'), findsNothing);
    expect(prefs.getString(SessionKeys.phone), isNull);
    expect(prefs.getString(SessionKeys.name), isNull);
    expect(prefs.getString(SessionKeys.role), isNull);
  });
}
