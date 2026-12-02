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

    expect(find.text('PG Connect'), findsOneWidget);
    expect(find.text('Try a demo'), findsOneWidget);
  });

  test('local account credentials and active session persist', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const password = 'local-demo-pass-123';
    final draft = await DemoAccountDraft.create(
      name: 'Local Owner',
      email: 'owner@example.com',
      phone: '9876543210',
      password: password,
    );
    final account = draft.toAccount(UserRole.owner);

    final firstContainer = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    await firstContainer.read(demoAccountsProvider.notifier).add(account);
    await firstContainer.read(authProvider.notifier).login(account.toAppUser());
    firstContainer.dispose();

    expect(prefs.getString(demoAccountsStorageKey), isNot(contains(password)));
    final restored = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(restored.dispose);

    expect(restored.read(authProvider)?.phone, '9876543210');
    final restoredAccount = restored
        .read(demoAccountsProvider)
        .singleWhere((item) => item.email == 'owner@example.com');
    expect(restoredAccount.role, UserRole.owner);
    await restored.read(authProvider.notifier).logout();
    expect(
      await restored
          .read(authProvider.notifier)
          .loginWithCredentials(email: 'OWNER@example.com', password: password),
      isTrue,
    );
    expect(restored.read(authProvider)?.name, 'Local Owner');
  });

  testWidgets('public sign-up offers tenant and owner only', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('PG Connect'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'New Tenant');
    await tester.enterText(fields.at(1), 'new.tenant@example.com');
    await tester.enterText(fields.at(2), '9876543210');
    await tester.enterText(fields.at(3), 'demo-pass-123');
    await tester.tap(find.text('Sign up').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('Client'), findsOneWidget);
    expect(find.text('Freelancer'), findsOneWidget);
    expect(find.text('Warden'), findsNothing);
    expect(find.text('Admin'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('role-tenant')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, New Tenant'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), '9876543210');
    expect(
      prefs.getString(demoAccountsStorageKey),
      contains('new.tenant@example.com'),
    );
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

    expect(find.text('PG Connect'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), isNull);
  });

  testWidgets('existing demo session is restored on app startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      SessionKeys.phone: '9000000002',
      SessionKeys.name: 'Arun',
      SessionKeys.role: 'tenant',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello, Arun'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), '9000000002');
    expect(prefs.getString(SessionKeys.name), 'Arun');
    expect(prefs.getString(SessionKeys.role), 'tenant');
  });
}
