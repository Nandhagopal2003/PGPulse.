import 'package:flutter/material.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/features/auth/demo_screen.dart';
import 'package:pgpulse/features/auth/otp_screen.dart';
import 'package:pgpulse/features/auth/phone_screen.dart';
import 'package:pgpulse/features/auth/role_select_screen.dart';
import 'package:pgpulse/features/auth/welcome_screen.dart';

abstract final class AuthRoutes {
  static const welcome = '/';
  static const phone = '/phone';
  static const otp = '/otp';
  static const role = '/role';
  static const demo = '/demo';

  static Route<void> onGenerate(RouteSettings settings) {
    final page = switch (settings.name) {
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

class AuthFlow extends StatelessWidget {
  const AuthFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      initialRoute: AuthRoutes.welcome,
      onGenerateRoute: AuthRoutes.onGenerate,
    );
  }
}
