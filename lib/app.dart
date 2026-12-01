import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/admin/admin_shell.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/owner/owner_shell.dart';
import 'package:pgpulse/features/tenant/tenant_shell.dart';
import 'package:pgpulse/features/warden/warden_shell.dart';

class PgPulseApp extends ConsumerWidget {
  const PgPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final home = user == null
        ? const AuthFlow(key: ValueKey('auth'))
        : HomeForRole(key: ValueKey(user.role), role: user.role);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          );
        },
        child: home,
      ),
    );
  }
}

class HomeForRole extends StatelessWidget {
  const HomeForRole({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    if (role == UserRole.admin && !kDebugMode) {
      return const _PrivateAdminNotice();
    }

    return switch (role) {
      UserRole.owner => const OwnerShell(),
      UserRole.tenant => const TenantShell(),
      UserRole.warden => const WardenShell(),
      UserRole.admin => const AdminShell(),
    };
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
