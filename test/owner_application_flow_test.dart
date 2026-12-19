import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('owner application gates dashboard and listing publication', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        localDataStoreProvider.overrideWithValue(LocalDataStore(preferences)),
      ],
    );
    addTearDown(container.dispose);

    final draft = await DemoAccountDraft.create(
      name: 'Pending Owner',
      email: 'pending@example.com',
      phone: '9000000020',
      password: 'LocalPass123',
    );
    final application = OwnerApplication(
      id: 'owner_application_pending_test',
      ownerId: '9000000020',
      ownerName: 'Pending Owner',
      mobile: '9000000020',
      email: 'pending@example.com',
      businessName: 'Pending PG',
      address: 'Porur, Chennai',
      buildingCount: 1,
      verificationDetails: 'Demo verification details',
      photoPaths: [],
      documentPaths: [],
      passwordSalt: draft.passwordSalt,
      passwordHash: draft.passwordHash,
      status: OwnerApplicationStatus.pending,
      submittedAt: DateTime(2026, 12, 13),
      history: [],
    );
    expect(
      container.read(ownerApplicationsProvider.notifier).submit(application),
      isTrue,
    );
    await container
        .read(authProvider.notifier)
        .loginApplicationStatus(
          const AppUser(
            name: 'Pending Owner',
            phone: '9000000020',
            role: UserRole.owner,
          ),
        );
    expect(
      container.read(ownerApplicationStatusProvider),
      OwnerApplicationStatus.pending,
    );
    expect(
      container
          .read(ownerPgsProvider)
          .any((pg) => pg.ownerId == application.ownerId),
      isFalse,
    );

    container
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    await container
        .read(authProvider.notifier)
        .activateApprovedOwner(
          container
              .read(ownerApplicationsProvider)
              .where((item) => item.id == application.id)
              .single,
        );
    expect(
      container.read(ownerApplicationStatusProvider),
      OwnerApplicationStatus.approved,
    );
    expect(
      container.read(approvedOwnerProfileCompleteProvider),
      isFalse,
    );
    await preferences.setBool(
      SessionKeys.ownerProfileComplete(application.ownerId),
      true,
    );
    container.refresh(approvedOwnerProfileCompleteProvider);
    expect(
      container.read(approvedOwnerProfileCompleteProvider),
      isTrue,
    );
    final pg = container
        .read(ownerPgsProvider)
        .where((item) => item.ownerId == application.ownerId)
        .single;
    expect(
      container.read(listingsProvider).any((item) => item.id == pg.id),
      isFalse,
    );
    await container.read(authProvider.notifier).logout();
    expect(
      await container
          .read(authProvider.notifier)
          .loginWithCredentials(
            email: 'pending@example.com',
            password: 'LocalPass123',
          ),
      isTrue,
    );

    container
        .read(ownerApplicationsProvider.notifier)
        .review(
          application.id,
          OwnerApplicationStatus.rejected,
          note: 'Please update verification details.',
        );
    expect(
      container.read(ownerApplicationStatusProvider),
      OwnerApplicationStatus.rejected,
    );
    expect(
      container
          .read(ownerApplicationsProvider)
          .where((item) => item.id == application.id)
          .single
          .history,
      hasLength(2),
    );
    await container.read(authProvider.notifier).logout();
    expect(
      await container
          .read(authProvider.notifier)
          .loginWithCredentials(
            email: 'pending@example.com',
            password: 'LocalPass123',
          ),
      isFalse,
    );
  });

  testWidgets('pending owner screen changes to dashboard after approval', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      AppOnboardingKeys.complete: true,
      SessionKeys.phone: '9000000021',
      SessionKeys.name: 'Pending Owner',
      SessionKeys.role: 'owner',
      'owner_profile_complete_v1_9000000021': true,
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        localDataStoreProvider.overrideWithValue(LocalDataStore(preferences)),
      ],
    );
    addTearDown(container.dispose);
    final application = OwnerApplication(
      id: 'owner_application_widget_test',
      ownerId: '9000000021',
      ownerName: 'Pending Owner',
      mobile: '9000000021',
      email: 'pending.widget@example.com',
      businessName: 'Widget PG',
      address: 'Porur, Chennai',
      buildingCount: 1,
      verificationDetails: 'Demo verification details',
      photoPaths: [],
      documentPaths: [],
      passwordSalt: 'AAAAAAAAAAAAAAAAAAAAAA==',
      passwordHash: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
      status: OwnerApplicationStatus.pending,
      submittedAt: DateTime(2026, 12, 13),
      history: [],
    );
    container.read(ownerApplicationsProvider.notifier).submit(application);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Application pending approval'), findsOneWidget);

    container
        .read(ownerApplicationsProvider.notifier)
        .review(application.id, OwnerApplicationStatus.approved);
    await container
        .read(authProvider.notifier)
        .activateApprovedOwner(
          container
              .read(ownerApplicationsProvider)
              .where((item) => item.id == application.id)
              .single,
        );
    await tester.pumpAndSettle();
    expect(find.text('Hello, Pending Owner'), findsOneWidget);
  });
}
