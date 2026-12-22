import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/owner/owner_shell.dart';
import 'package:pgpulse/features/warden/warden_profile_page.dart';
import 'package:pgpulse/features/warden/warden_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('role change clears previous dashboard routes', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      AppOnboardingKeys.complete: true,
      SessionKeys.phone: '9000000003',
      SessionKeys.name: 'Kumar',
      SessionKeys.role: UserRole.warden.name,
      SessionKeys.wardenInvitationId: 'staff_kumar',
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WardenShell), findsOneWidget);

    await tester.tap(find.text('Profile').first);
    await tester.pumpAndSettle();
    expect(find.byType(WardenProfilePage), findsOneWidget);

    await container
        .read(authProvider.notifier)
        .login(
          const AppUser(
            name: 'Ramesh',
            phone: '9000000001',
            role: UserRole.owner,
          ),
        );
    await tester.pumpAndSettle();

    expect(find.byType(OwnerShell), findsOneWidget);
    expect(find.byType(WardenShell), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });
}
