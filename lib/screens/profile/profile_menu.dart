import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/tenant/bookings_page.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/features/tenant/tenant_profile_page.dart';
import 'package:pgpulse/screens/profile/notifications_screen.dart';
import 'package:pgpulse/screens/profile/placeholder_screen.dart';
import 'package:pgpulse/screens/profile/settings_screen.dart';
import 'package:pgpulse/screens/profile/transactions_screen.dart';
import 'package:pgpulse/screens/saved/saved_screen.dart';

class TenantAvatarButton extends ConsumerWidget {
  const TenantAvatarButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final profile = ref.watch(tenantExperienceProvider).profile;
    final account = ref
        .watch(demoAccountsProvider)
        .where((item) => item.phone == user?.phone)
        .firstOrNull;
    final name = user?.name ?? 'Tenant';
    final initial = name.trim().isEmpty
        ? 'N'
        : name.trim().substring(0, 1).toUpperCase();
    final email =
        profile?.email ??
        account?.email ??
        // TODO: Replace this fallback email with backend account data.
        'nandhagopal3710@gmail.com';

    return IconButton(
      tooltip: 'Profile menu',
      padding: EdgeInsets.zero,
      onPressed: () => _openMenu(context, ref, name, email, initial),
      icon: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: Text(
          initial,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _openMenu(
    BuildContext context,
    WidgetRef ref,
    String name,
    String email,
    String initial,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProfileMenuSheet(
        name: name,
        email: email,
        initial: initial,
        onNavigate: (title) {
          final page = switch (title) {
            'My Profile' => const TenantProfilePage(),
            'Saved PGs' => const SavedScreen(),
            'Booking History' => const BookingsPage(),
            'Transactions & Payments' => const TransactionsScreen(),
            'Notifications' => const NotificationsScreen(),
            'Settings' => const SettingsScreen(),
            _ => ProfilePlaceholderScreen(title: title),
          };
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => switch (title) {
                'My Profile' => Scaffold(
                  appBar: AppBar(title: const Text('My Profile')),
                  body: page,
                ),
                'Saved PGs' => Scaffold(
                  appBar: AppBar(title: const Text('Saved PGs')),
                  body: page,
                ),
                'Booking History' => Scaffold(
                  appBar: AppBar(title: const Text('Booking History')),
                  body: page,
                ),
                'Transactions & Payments' => page,
                'Notifications' => page,
                'Settings' => page,
                _ => page,
              },
            ),
          );
        },
        onSignOut: () => confirmAndLogout(context, ref),
      ),
    );
  }
}

class TenantNotificationButton extends StatelessWidget {
  const TenantNotificationButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        );
      },
      icon: const Icon(Icons.notifications_none),
    );
  }
}

class ProfileMenuSheet extends StatelessWidget {
  const ProfileMenuSheet({
    super.key,
    required this.name,
    required this.email,
    required this.initial,
    required this.onNavigate,
    required this.onSignOut,
  });

  final String name;
  final String email;
  final String initial;
  final ValueChanged<String> onNavigate;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: Theme.of(context).textTheme.titleLarge),
                      Text(email, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final (index, section) in _menuSections.indexed) ...[
            if (index > 0) const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                section.title,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: AppColors.textMuted),
              ),
            ),
            for (final item in section.items)
              ListTile(
                leading: Icon(item.icon, color: AppColors.text),
                title: Text(item.label),
                onTap: () {
                  Navigator.of(context).pop();
                  onNavigate(item.label);
                },
              ),
          ],
          const Divider(height: 24),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              'Account action',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: AppColors.textMuted),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.vacant),
            title: const Text(
              'Sign Out',
              style: TextStyle(
                color: AppColors.vacant,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () {
              Navigator.of(context).pop();
              onSignOut();
            },
          ),
        ],
      ),
    );
  }
}

const _menuSections = <_MenuSection>[
  _MenuSection('Account', [
    _MenuItem('My Profile', Icons.person_outline),
    _MenuItem('Saved PGs', Icons.favorite_border),
    _MenuItem('Booking History', Icons.history),
    _MenuItem('Transactions & Payments', Icons.account_balance_wallet_outlined),
  ]),
  _MenuSection('Preferences', [
    _MenuItem('Notifications', Icons.notifications_none),
    _MenuItem('Settings', Icons.settings_outlined),
  ]),
];

class _MenuSection {
  const _MenuSection(this.title, this.items);

  final String title;
  final List<_MenuItem> items;
}

class _MenuItem {
  const _MenuItem(this.label, this.icon);

  final String label;
  final IconData icon;
}
