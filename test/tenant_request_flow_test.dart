import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/owner/owner_home_page.dart';
import 'package:pgpulse/screens/my_stay/my_stay_screen.dart';
import 'package:pgpulse/screens/profile/support_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'My Stay submits separate requests and complaints visible to owner',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await _tenantContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: MyStayScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Requests & Complaints'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Raise a Request'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Room light');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'The light needs replacement.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
      await tester.pumpAndSettle();

      expect(container.read(tenantRequestsProvider), hasLength(1));
      final complaintsBefore = container.read(complaintsProvider).length;

      await tester.tap(find.text('Requests & Complaints'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Raise a Complaint'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Leaking tap');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'The bathroom tap is leaking.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
      await tester.pumpAndSettle();

      expect(container.read(tenantRequestsProvider), hasLength(1));
      expect(
        container.read(complaintsProvider),
        hasLength(complaintsBefore + 1),
      );
      expect(
        container.read(complaintsProvider).first.category,
        ComplaintCategory.general,
      );

      await container.read(authProvider.notifier).logout();
      await container
          .read(authProvider.notifier)
          .login(
            const AppUser(
              name: 'Ramesh',
              phone: '9000000001',
              role: UserRole.owner,
            ),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: OwnerHomePage())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Requests & Complaints'));
      await tester.tap(find.text('Requests & Complaints'));
      await tester.pumpAndSettle();
      expect(find.text('Tenant Requests'), findsOneWidget);
      expect(find.text('Pending'), findsNWidgets(2));
      await tester.ensureVisible(find.text('View All Requests ->'));
      await tester.tap(find.text('View All Requests ->'));
      await tester.pumpAndSettle();

      expect(find.text('Room light'), findsOneWidget);
      expect(find.text('The light needs replacement.'), findsOneWidget);
      expect(find.text('Leaking tap'), findsNothing);
    },
  );

  testWidgets(
    'My Stay contacts assigned Warden and Support has no duplicates',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await _tenantContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: MyStayScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Contact Warden'));
      await tester.pumpAndSettle();
      expect(find.text('Kumar'), findsOneWidget);
      expect(find.text('+91 90000 00003'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SupportScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PG owner'), findsOneWidget);
      expect(find.text('Contact Warden'), findsNothing);
      expect(find.text('Raise complaint'), findsNothing);
      expect(find.text('Maintenance'), findsNothing);
      expect(find.text('My Complaints'), findsOneWidget);
      expect(find.text('FAQs'), findsOneWidget);
    },
  );
}

Future<ProviderContainer> _tenantContainer() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final store = LocalDataStore(preferences);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      localDataStoreProvider.overrideWithValue(store),
    ],
  );
  await container
      .read(authProvider.notifier)
      .login(
        const AppUser(name: 'Arun', phone: '9000000002', role: UserRole.tenant),
      );
  return container;
}
