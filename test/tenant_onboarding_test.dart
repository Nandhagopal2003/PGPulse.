import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('tenant profile and completion persist per local account', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final overrides = [
      sharedPreferencesProvider.overrideWithValue(preferences),
    ];
    final first = ProviderContainer(overrides: overrides);
    await first
        .read(authProvider.notifier)
        .login(
          const AppUser(
            name: 'Taylor Tenant',
            phone: '9876543210',
            role: UserRole.tenant,
          ),
        );
    const profile = TenantProfile(
      fullName: 'Taylor Tenant',
      preferredCity: 'Chennai',
      accommodation: 'No preference',
      occupation: 'Student',
      roomSharing: 'No preference',
      foodPreference: 'Both',
      facilities: {'Wi-Fi', 'Laundry'},
    );

    await first.read(tenantExperienceProvider.notifier).saveProfile(profile);
    await first.read(tenantExperienceProvider.notifier).completeOnboarding();
    first.dispose();

    final restored = ProviderContainer(overrides: overrides);
    addTearDown(restored.dispose);
    expect(
      restored.read(tenantExperienceProvider).profile?.preferredCity,
      'Chennai',
    );
    expect(restored.read(tenantExperienceProvider).isComplete, isTrue);

    await restored.read(authProvider.notifier).logout();
    await restored
        .read(authProvider.notifier)
        .login(
          const AppUser(
            name: 'Another Tenant',
            phone: '9876543211',
            role: UserRole.tenant,
          ),
        );
    expect(restored.read(tenantExperienceProvider).profile, isNull);
    expect(restored.read(tenantExperienceProvider).isComplete, isFalse);
  });

  testWidgets('owner session bypasses tenant onboarding', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      SessionKeys.phone: '9000000001',
      SessionKeys.name: 'Ramesh',
      SessionKeys.role: 'owner',
      AppOnboardingKeys.complete: true,
    });
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello, Ramesh'), findsOneWidget);
    expect(find.text("Let's set up your profile"), findsNothing);
  });
}
