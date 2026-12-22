import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/features/auth/owner_profile_setup_screen.dart';
import 'package:pgpulse/features/auth/phone_screen.dart';
import 'package:pgpulse/features/auth/owner_enquiry_screen.dart';
import 'package:pgpulse/features/auth/warden_registration_screen.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/warden_invitation.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('three-step onboarding leads to login and signup', (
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

    expect(find.byType(AppOnboardingScreen), findsOneWidget);
    expect(find.text('Find your perfect PG'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();
    expect(find.text('Compare before you choose'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();
    expect(find.text('Stay connected, always'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Explore PG'));
    await tester.pumpAndSettle();

    expect(find.byType(PhoneScreen), findsOneWidget);
    expect(find.text('Get Started now'), findsOneWidget);
    expect(find.text('PGPulse'), findsNothing);
    expect(find.text('Try a demo'), findsOneWidget);
    expect(prefs.getBool(AppOnboardingKeys.complete), isTrue);
  });

  testWidgets('old onboarding completion does not skip the new flow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_onboarding_complete_v2': true,
      SessionKeys.phone: '9876543210',
      SessionKeys.name: 'Existing Tenant',
      SessionKeys.role: UserRole.tenant.name,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppOnboardingScreen), findsOneWidget);
    expect(find.text('Find your perfect PG'), findsOneWidget);
  });

  test('local account credentials and active session persist', () async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();
    const password = 'local-demo-pass-123';
    final draft = await DemoAccountDraft.create(
      name: 'Local Owner',
      email: 'owner@example.com',
      phone: '9876543210',
      password: password,
    );
    final account = draft.toAccount(UserRole.tenant);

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
    expect(restoredAccount.role, UserRole.tenant);
    await restored.read(authProvider.notifier).logout();
    expect(
      await restored
          .read(authProvider.notifier)
          .loginWithCredentials(email: 'OWNER@example.com', password: password),
      isTrue,
    );
    expect(restored.read(authProvider)?.name, 'Local Owner');
  });

  testWidgets('public sign-up automatically creates a tenant', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'New Tenant');
    await tester.enterText(fields.at(1), 'new.tenant@example.com');
    await tester.enterText(fields.at(2), '9876543210');
    await tester.enterText(fields.at(3), 'demo-pass-123');
    await tester.tap(find.text('Sign up').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('Select your Role'), findsNothing);
    expect(find.text('PG User / Tenant'), findsNothing);
    expect(find.text('PG Owner'), findsNothing);
    expect(find.text('Warden'), findsNothing);
    expect(find.text('Admin'), findsNothing);
    expect(find.text("Let's set up your profile"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('tenant-preferred-city')),
      320,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('tenant-profile-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your preferred city.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('tenant-preferred-city')),
      'Chennai',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Hi, New Tenant'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), '+919876543210');
    expect(
      prefs.getString(demoAccountsStorageKey),
      contains('new.tenant@example.com'),
    );

    await tester.tap(find.byTooltip('Profile menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(prefs.getString(SessionKeys.phone), isNull);

    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).at(0),
      'new.tenant@example.com',
    );
    await tester.enterText(find.byType(TextField).at(2), 'demo-pass-123');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();

    expect(find.text('Hi, New Tenant'), findsOneWidget);
    expect(find.text("Let's set up your profile"), findsNothing);
    expect(find.text('PG User / Tenant'), findsNothing);
  });

  testWidgets('owner enquiry link opens the enquiry screen', (tester) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Are you a PG Owner?'));
    await tester.pumpAndSettle();

    expect(find.byType(OwnerEnquiryScreen), findsOneWidget);
    expect(find.text('Apply to List Your PG'), findsOneWidget);
    expect(find.text('Contact via WhatsApp'), findsOneWidget);
    expect(find.text('Contact via Email'), findsOneWidget);
  });

  testWidgets('warden invitation activates a local Warden account', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final invitation = container
        .read(staffProvider.notifier)
        .invite(
          name: 'Invited Warden',
          phone: '9876543212',
          email: 'warden@example.com',
          pgId: AppConstants.ownerPgId,
        );
    expect(invitation, isNotNull);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: WardenRegistrationScreen(token: invitation!.token),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invited Warden'), findsOneWidget);
    expect(find.text('9876543212'), findsOneWidget);
    expect(find.text('warden@example.com'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(4), 'warden-pass-123');
    await tester.enterText(find.byType(TextField).at(5), 'warden-pass-123');
    await tester.scrollUntilVisible(
      find.textContaining('I accept'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged!(
      true,
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Activate Account'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Activate Account'),
        )
        .onPressed!();
    await tester.pumpAndSettle();

    expect(container.read(authProvider)?.role, UserRole.warden);
    expect(
      container
          .read(wardenInvitationsProvider)
          .where((item) => item.token == invitation.token)
          .single
          .status,
      WardenInvitationStatus.accepted,
    );
  });

  testWidgets('warden invitation rejects an invalid token', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          home: WardenRegistrationScreen(token: 'invalid-token'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('This Warden invitation link is invalid.'),
      findsOneWidget,
    );
  });

  test('warden invitation status distinguishes expired and used links', () {
    final now = DateTime.now();
    final expired = WardenInvitation(
      id: 'expired',
      token: 'expired-token',
      ownerId: 'owner',
      pgId: 'pg',
      name: 'Warden',
      phone: '9876543210',
      email: 'warden@example.com',
      createdAt: now.subtract(const Duration(days: 8)),
      expiresAt: now.subtract(const Duration(days: 1)),
      status: WardenInvitationStatus.pending,
    );
    final used = WardenInvitation(
      id: 'used',
      token: 'used-token',
      ownerId: 'owner',
      pgId: 'pg',
      name: 'Warden',
      phone: '9876543210',
      email: 'warden@example.com',
      createdAt: now,
      expiresAt: now.add(const Duration(days: 7)),
      status: WardenInvitationStatus.accepted,
    );

    expect(expired.effectiveStatus, WardenInvitationStatus.expired);
    expect(used.effectiveStatus, WardenInvitationStatus.accepted);
  });

  testWidgets('owner role is not offered during public tenant sign-up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'New Owner');
    await tester.enterText(fields.at(1), 'new.owner@example.com');
    await tester.enterText(fields.at(2), '9876543211');
    await tester.enterText(fields.at(3), 'demo-pass-123');
    await tester.tap(find.text('Sign up').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.byType(OwnerProfileSetupScreen), findsNothing);
    expect(find.text('Select your Role'), findsNothing);
    expect(find.text('PG Owner'), findsNothing);
    expect(find.text("Let's set up your profile"), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), '+919876543211');
    expect(prefs.getString(SessionKeys.role), 'tenant');
    expect(
      prefs.getString(demoAccountsStorageKey),
      contains('new.owner@example.com'),
    );
  });

  test('public demo lookup excludes internal roles', () {
    expect(demoAccountFor('9000000003'), isNull);
    expect(demoAccountFor('9000000004'), isNull);
    expect(
      demoAccountsFor(includeInternal: false).map((account) => account.role),
      containsAll([UserRole.tenant]),
    );
  });

  testWidgets('phone-only login can sign in to the seeded Warden account', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log in').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '9000000003');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    expect(find.text('Verification Code'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(prefs.getString(SessionKeys.phone), '9000000003');
    expect(prefs.getString(SessionKeys.role), UserRole.warden.name);
  });

  testWidgets('phone-only login can sign in to the seeded Admin account', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log in').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '9000000004');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    expect(find.text('Verification Code'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(prefs.getString(SessionKeys.phone), '9000000004');
    expect(prefs.getString(SessionKeys.role), UserRole.admin.name);
  });

  testWidgets('demo login opens the owner shell and logout returns', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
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

    expect(find.byType(PhoneScreen), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), isNull);
  });

  testWidgets('completed tenant profile opens dashboard directly', (
    tester,
  ) async {
    const profile = TenantProfile(
      fullName: 'Arun',
      preferredCity: 'Chennai',
      accommodation: 'No preference',
      occupation: 'Prefer not to say',
      roomSharing: 'No preference',
      foodPreference: 'No preference',
    );
    SharedPreferences.setMockInitialValues({
      AppOnboardingKeys.complete: true,
      SessionKeys.phone: '9000000002',
      SessionKeys.name: 'Arun',
      SessionKeys.role: 'tenant',
      TenantExperienceKeys.profile('9000000002'): jsonEncode(profile.toJson()),
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi, Arun'), findsOneWidget);
    expect(prefs.getString(SessionKeys.phone), '9000000002');
    expect(prefs.getString(SessionKeys.name), 'Arun');
    expect(prefs.getString(SessionKeys.role), 'tenant');
  });
}
