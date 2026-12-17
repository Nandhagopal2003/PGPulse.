import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/features/auth/demo_screen.dart';
import 'package:pgpulse/features/auth/otp_screen.dart';
import 'package:pgpulse/features/auth/owner_enquiry_screen.dart';
import 'package:pgpulse/features/auth/owner_profile_setup_screen.dart';
import 'package:pgpulse/features/auth/phone_screen.dart';
import 'package:pgpulse/features/auth/role_select_screen.dart';
import 'package:pgpulse/features/auth/warden_registration_screen.dart';
import 'package:pgpulse/features/auth/welcome_screen.dart';

abstract final class AuthRoutes {
  static const welcome = '/';
  static const onboarding = '/onboarding';
  static const phone = '/phone';
  static const otp = '/otp';
  static const role = '/role';
  static const ownerProfile = '/owner-profile';
  static const ownerEnquiry = '/owner-enquiry';
  static const wardenRegistration = '/warden-registration';
  static const demo = '/demo';

  static Route<void> onGenerate(RouteSettings settings) {
    final page = switch (settings.name) {
      onboarding => const AppOnboardingScreen(),
      phone => const PhoneScreen(),
      otp => switch (settings.arguments) {
        DemoAccountDraft draft => OtpScreen(phone: draft.phone, signup: draft),
        String phone => OtpScreen(phone: phone),
        _ => const WelcomeScreen(),
      },
      role => switch (settings.arguments) {
        DemoAccountDraft draft => RoleSelectScreen(
          phone: draft.phone,
          signup: draft,
        ),
        String phone => RoleSelectScreen(phone: phone),
        _ => const WelcomeScreen(),
      },
      ownerProfile => switch (settings.arguments) {
        DemoAccountDraft draft => OwnerProfileSetupScreen(draft: draft),
        _ => const WelcomeScreen(),
      },
      ownerEnquiry => const OwnerEnquiryScreen(),
      wardenRegistration => switch (settings.arguments) {
        String token => WardenRegistrationScreen(token: token),
        _ => const WelcomeScreen(),
      },
      demo => const DemoScreen(),
      _ => const WelcomeScreen(),
    };

    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class AuthFlow extends ConsumerWidget {
  const AuthFlow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(sharedPreferencesProvider);
    final initialRoute = preferences.getBool(AppOnboardingKeys.complete) == true
        ? AuthRoutes.phone
        : AuthRoutes.onboarding;

    return Navigator(
      initialRoute: initialRoute,
      onGenerateInitialRoutes: (_, initialRoute) => [
        AuthRoutes.onGenerate(RouteSettings(name: initialRoute)),
      ],
      onGenerateRoute: AuthRoutes.onGenerate,
    );
  }
}
