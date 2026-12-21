import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/phone_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test(
    'invited Warden registration matches email and mobile and persists',
    () async {
      SharedPreferences.setMockInitialValues({
        AppOnboardingKeys.complete: true,
      });
      final preferences = await SharedPreferences.getInstance();
      final store = LocalDataStore(preferences);
      final overrides = [
        sharedPreferencesProvider.overrideWithValue(preferences),
        localDataStoreProvider.overrideWithValue(store),
      ];
      final container = ProviderContainer(overrides: overrides);
      container.read(planProvider.notifier).setPlan(PgPlan.free);

      expect(
        container
            .read(staffProvider.notifier)
            .invite(
              name: 'Raja Kumar',
              email: 'raja@example.com',
              phone: '9841011000',
              pgId: 'pg_balaji',
            ),
        isNotNull,
      );
      expect(
        container
            .read(staffProvider.notifier)
            .invite(
              name: 'Another Raja',
              email: 'RAJA@example.com',
              phone: '9841011001',
              pgId: 'pg_balaji',
            ),
        isNull,
      );
      final draft = await DemoAccountDraft.create(
        name: 'Raja Kumar',
        email: 'raja@example.com',
        phone: '9841011001',
        password: 'LocalPass123',
        wardenRegistration: true,
      );
      await expectLater(
        container.read(authProvider.notifier).registerInvitedWarden(draft),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'No Warden invitation found. Contact your PG owner.',
          ),
        ),
      );
      expect(
        container
            .read(staffProvider)
            .singleWhere((member) => member.email == 'raja@example.com')
            .registered,
        isFalse,
      );

      final invitedDraft = await DemoAccountDraft.create(
        name: 'Raja Kumar',
        email: 'RAJA@example.com',
        phone: '9841011000',
        password: 'LocalPass123',
        wardenRegistration: true,
      );
      await container
          .read(authProvider.notifier)
          .registerInvitedWarden(invitedDraft);
      expect(container.read(authProvider)?.role, UserRole.warden);
      expect(container.read(authProvider)?.name, 'Raja Kumar');
      final registered = container
          .read(staffProvider)
          .singleWhere((member) => member.email == 'raja@example.com');
      expect(registered.registered, isTrue);
      expect(registered.pgId, 'pg_balaji');
      final registeredAccount = container
          .read(demoAccountsProvider)
          .singleWhere((account) => account.email == 'raja@example.com');
      expect(registeredAccount.wardenInvitationId, registered.id);
      expect(container.read(authProvider)?.wardenInvitationId, registered.id);

      await container.read(authProvider.notifier).logout();
      expect(
        await container
            .read(authProvider.notifier)
            .loginWithCredentials(
              email: 'RAJA@example.com',
              password: 'LocalPass123',
            ),
        isTrue,
      );
      await container.read(authProvider.notifier).logout();
      await store.flush();
      container.dispose();

      final restored = ProviderContainer(overrides: overrides);
      addTearDown(restored.dispose);
      final restoredWarden = restored
          .read(staffProvider)
          .singleWhere((member) => member.email == 'raja@example.com');
      expect(restoredWarden.registered, isTrue);
      expect(restoredWarden.pgId, 'pg_balaji');
      final restoredAccount = restored
          .read(demoAccountsProvider)
          .singleWhere((account) => account.email == 'raja@example.com');
      expect(restoredAccount.role, UserRole.warden);
      expect(restoredAccount.wardenInvitationId, restoredWarden.id);
    },
  );

  testWidgets('Warden public signup is not offered', (tester) async {
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const MaterialApp(home: PhoneScreen()),
      ),
    );

    expect(find.text('Warden? Register with an invitation'), findsNothing);
    expect(find.text('Are you a PG Owner?'), findsOneWidget);
  });

  testWidgets('Owner invite completes the local Warden signup and login flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          localDataStoreProvider.overrideWithValue(LocalDataStore(preferences)),
        ],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try a demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramesh'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add Warden'));
    await tester.tap(find.text('Add Warden'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Raja Kumar');
    await tester.enterText(find.byType(TextField).at(1), '9841011000');
    await tester.enterText(find.byType(TextField).at(2), 'raja@example.com');
    await tester.tap(find.text('Save Invitation'));
    await tester.pumpAndSettle();
    expect(find.text('Warden invitation'), findsOneWidget);
    expect(find.text('Share Invitation'), findsOneWidget);
    final invitationLink = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    final token = Uri.parse(invitationLink).queryParameters['token']!;
    Navigator.of(tester.element(find.text('Warden invitation'))).pop();
    await tester.pumpAndSettle();

    await _logout(tester);
    Navigator.of(
      tester.element(find.byType(PhoneScreen)),
    ).pushNamed(AuthRoutes.wardenRegistration, arguments: token);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(4), 'LocalPass123');
    await tester.enterText(find.byType(TextField).at(5), 'LocalPass123');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.widgetWithText(FilledButton, 'Activate Account'));
    await tester.pumpAndSettle();
    expect(find.text("Sri Balaji Men's PG"), findsOneWidget);

    await _logout(tester);
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'raja@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'LocalPass123');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsNothing);
    expect(find.text("Sri Balaji Men's PG"), findsOneWidget);

    await _logout(tester);
    await tester.tap(find.text('Try a demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramesh'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Wardens'));
    expect(find.text('Raja Kumar'), findsOneWidget);
    expect(find.text('Registered'), findsNWidgets(3));
  });
}

Future<void> _logout(WidgetTester tester) async {
  final directLogOut = find.text('Log out');
  if (directLogOut.evaluate().isEmpty) {
    final profile = find.byTooltip('Profile');
    if (profile.evaluate().isEmpty) {
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
    } else {
      await tester.tap(profile.first);
      await tester.pumpAndSettle();
    }
  }
  await tester.tap(find.text('Log out').last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, 'Log out'));
  await tester.pumpAndSettle();
}
