import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/app.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/phone_screen.dart';
import 'package:pgpulse/features/auth/welcome_screen.dart';
import 'package:pgpulse/screens/pgpulse_splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('splash shows the supplied icon and wordmark before auth', (
    tester,
  ) async {
    await _setScreenSize(tester, const Size(400, 800));
    final preferences = await _emptyPreferences();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const PgPulseApp(),
      ),
    );

    expect(find.byType(PGPulseSplashScreen), findsOneWidget);
    expect(
      find.byKey(const ValueKey('pgpulse-splash-wordmark')),
      findsOneWidget,
    );
    expect(find.text('THE HEARTBEAT OF YOUR STAY'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      const Color(0xFF0A1428),
    );

    final background = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('pgpulse-splash-background')),
    );
    expect(
      (background.decoration as BoxDecoration).gradient,
      isA<RadialGradient>(),
    );

    final image = tester.widget<Image>(
      find.byKey(const ValueKey('pgpulse-splash-icon')),
    );
    expect(
      image.image,
      isA<AssetImage>().having(
        (asset) => asset.assetName,
        'assetName',
        'assets/branding/pgpulse_icon.png',
      ),
    );
    expect(image.fit, BoxFit.contain);
    expect(image.filterQuality, FilterQuality.high);

    final wordmark = tester.widget<Text>(
      find.byKey(const ValueKey('pgpulse-splash-wordmark')),
    );
    expect(wordmark.style?.fontSize, 48);
    expect(wordmark.style?.letterSpacing, -0.5);
    final wordmarkSpan = wordmark.textSpan! as TextSpan;
    final spans = wordmarkSpan.children!.cast<TextSpan>();
    expect(spans[0].text, 'PG');
    expect(spans[0].style?.color, Colors.white);
    expect(spans[0].style?.fontWeight, FontWeight.w700);
    expect(spans[1].text, 'Pulse');
    expect(spans[1].style?.color, const Color(0xFF7FE3F0));
    expect(spans[1].style?.fontWeight, FontWeight.w500);

    await tester.pumpAndSettle();
    expect(find.byType(PGPulseSplashScreen), findsNothing);
    expect(find.byType(PhoneScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.text('Get Started now'), findsOneWidget);
    expect(find.text('Try a demo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash fits a short landscape screen', (tester) async {
    await _setScreenSize(tester, const Size(300, 160));
    final preferences = await _emptyPreferences();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const PgPulseApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(PGPulseSplashScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Future<void> _setScreenSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<SharedPreferences> _emptyPreferences() async {
  SharedPreferences.setMockInitialValues({AppOnboardingKeys.complete: true});
  return SharedPreferences.getInstance();
}
