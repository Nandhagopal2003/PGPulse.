import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/features/admin/admin_shell.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/app_onboarding_screen.dart';
import 'package:pgpulse/features/auth/owner_pending_approval_screen.dart';
import 'package:pgpulse/features/auth/owner_profile_setup_screen.dart';
import 'package:pgpulse/features/owner/owner_shell.dart';
import 'package:pgpulse/screens/pgpulse_splash_screen.dart';
import 'package:pgpulse/features/tenant/tenant_shell.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/features/tenant/tenant_profile_setup_page.dart';
import 'package:pgpulse/features/warden/warden_shell.dart';

class PgPulseApp extends ConsumerStatefulWidget {
  const PgPulseApp({super.key});

  @override
  ConsumerState<PgPulseApp> createState() => _PgPulseAppState();
}

class _PgPulseAppState extends ConsumerState<PgPulseApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;
  Uri? _pendingLink;
  bool _startupComplete = false;
  AppUser? _activeUser;

  @override
  void initState() {
    super.initState();
    _appLinks = AppLinks();
    _linkSubscription = _appLinks.uriLinkStream.listen(_handleIncomingLink);
    _loadInitialLink();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_startupComplete) {
      ref.listen<AppUser?>(authProvider, (previous, next) {
        if (_sameRouteUser(_activeUser, next)) return;
        _activeUser = next;
        _replaceRoot(next);
      });
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: PGPulseSplashScreen(onStartupComplete: _onStartupComplete),
      onGenerateRoute: AuthRoutes.onGenerate,
    );
  }

  bool _sameRouteUser(AppUser? first, AppUser? second) {
    if (first == null || second == null) return first == second;
    return first.phone == second.phone && first.role == second.role;
  }

  void _onStartupComplete(AppUser? user) {
    if (!mounted || _startupComplete) return;
    _startupComplete = true;
    _activeUser = user;
    _replaceRoot(user);
    final pendingLink = _pendingLink;
    _pendingLink = null;
    if (pendingLink != null) {
      _handleIncomingLink(pendingLink);
    }
    setState(() {});
  }

  Future<void> _loadInitialLink() async {
    final uri = await _appLinks.getInitialLink();
    if (uri != null) {
      _handleIncomingLink(uri);
    }
  }

  void _handleIncomingLink(Uri uri) {
    if (uri.scheme != 'pgpulse' || uri.host != 'warden-register') {
      return;
    }
    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) {
      return;
    }
    if (!_startupComplete) {
      _pendingLink = uri;
      return;
    }
    _navigatorKey.currentState?.pushNamed(
      AuthRoutes.wardenRegistration,
      arguments: token,
    );
  }

  void _replaceRoot(AppUser? user) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      throw StateError('The app navigator is not ready.');
    }

    final onboardingComplete =
        ref
            .read(sharedPreferencesProvider)
            .getBool(AppOnboardingKeys.complete) ==
        true;
    final page = user == null || !onboardingComplete
        ? const AuthFlow(key: ValueKey('auth'))
        : HomeForRole(
            key: ValueKey('${user.phone}-${user.role.name}'),
            role: user.role,
          );
    navigator.pushAndRemoveUntil<void>(_fadeRoute(page), (_) => false);
  }

  PageRoute<void> _fadeRoute(Widget page) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      },
    );
  }
}

class HomeForRole extends ConsumerWidget {
  const HomeForRole({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (role == UserRole.admin && !kDebugMode) {
      return const _PrivateAdminNotice();
    }

    return switch (role) {
      UserRole.owner => switch (ref.watch(ownerApplicationStatusProvider)) {
        OwnerApplicationStatus.approved =>
          ref.watch(approvedOwnerProfileCompleteProvider)
              ? const OwnerShell()
              : const OwnerProfileSetupScreen(),
        _ => const OwnerPendingApprovalScreen(),
      },
      UserRole.tenant => const TenantExperienceGate(),
      UserRole.warden => const WardenShell(),
      UserRole.admin => const AdminShell(),
    };
  }
}

class TenantExperienceGate extends ConsumerWidget {
  const TenantExperienceGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final account = ref
        .watch(demoAccountsProvider)
        .where((item) => item.phone == user?.phone)
        .firstOrNull;
    if (account?.isSeeded == true) {
      return const TenantShell();
    }

    final experience = ref.watch(tenantExperienceProvider);
    if (experience.profile != null) {
      return const TenantShell();
    }

    return TenantProfileSetupPage(
      key: ValueKey(experience.userId),
      firstRun: true,
      onSaved: () {},
    );
  }
}

class _PrivateAdminNotice extends ConsumerWidget {
  const _PrivateAdminNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 16),
              Text(
                'Admin access is private',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'The public app is for tenants and PG owners. Admin tools are not available here.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.read(authProvider.notifier).logout(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
