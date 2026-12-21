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

    await tester.tap(find.text('Approvals').last);
    await tester.pumpAndSettle();
    expect(find.text('Malar Residency'), findsWidgets);
    expect(find.text('Owner: Meenakshi · Porur'), findsOneWidget);
    expect(find.text('TNEB bill submitted'), findsOneWidget);
    expect(find.text('ID check pending'), findsOneWidget);
    expect(find.text('Property video preview'), findsOneWidget);
    expect(find.textContaining('24 beds'), findsOneWidget);

    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PGs').last);
    await tester.pumpAndSettle();
    expect(find.text('All PGs'), findsOneWidget);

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

    await tester.tap(find.text('Approvals').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject').first);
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
    final directLogOut = find.text('Log out');
    if (directLogOut.evaluate().isNotEmpty) {
      await tester.tap(directLogOut.last);
      await tester.pumpAndSettle();
    } else {
      final profile = find.byTooltip('Profile');
      if (profile.evaluate().isNotEmpty) {
        await tester.tap(profile.first);
        await tester.pumpAndSettle();
        final logOutText = find.text('Log out');
        if (logOutText.evaluate().isNotEmpty) {
          await tester.tap(logOutText.last);
          await tester.pumpAndSettle();
        } else {
          final logOutTooltip = find.byTooltip('Log out');
          if (logOutTooltip.evaluate().isNotEmpty) {
            await tester.tap(logOutTooltip.first);
            await tester.pumpAndSettle();
          }
        }
      } else {
        final profileText = find.text('Profile');
        if (profileText.evaluate().isNotEmpty) {
          await tester.tap(profileText.last);
          await tester.pumpAndSettle();
          final logOutText = find.text('Log out');
          if (logOutText.evaluate().isNotEmpty) {
            await tester.tap(logOutText.last);
            await tester.pumpAndSettle();
          }
        } else {
          await tester.tap(find.byTooltip('Log out').first);
          await tester.pumpAndSettle();
        }
      }
    }
  }
  final confirm = find.widgetWithText(TextButton, 'Log out');
  if (confirm.evaluate().isNotEmpty) {
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }
}
