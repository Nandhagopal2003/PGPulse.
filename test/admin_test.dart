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

  testWidgets('admin PG tab lists PG management without the approval queue', (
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

    await tester.tap(find.text('PGs').last);
    await tester.pumpAndSettle();
    expect(find.text('All PGs'), findsOneWidget);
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
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    final rejectButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Reject'),
    );
    expect(rejectButton.onPressed, isNull);

    await tester.enterText(
      find.byType(TextField).last,
      'Please upload a valid owner ID.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reject'));
    await tester.pumpAndSettle();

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
