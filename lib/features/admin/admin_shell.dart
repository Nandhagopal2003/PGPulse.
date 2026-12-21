import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/admin/admin_home_page.dart';
import 'package:pgpulse/features/admin/admin_pgs_page.dart';
import 'package:pgpulse/features/admin/admin_profile_page.dart';
import 'package:pgpulse/features/admin/admin_revenue_page.dart';
import 'package:pgpulse/features/admin/admin_approvals_page.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final user = ref.watch(authProvider);
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Admin';
    final initial = name.substring(0, 1).toUpperCase();

    return RoleShell(
      selectedIndex: _selectedIndex,
      onSelected: (index) => setState(() => _selectedIndex = index),
      appBarActions: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AdminProfilePage()),
          ),
          child: const Text('Profile'),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AdminProfilePage()),
            ),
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
          ),
        ),
      ],
      pages: [
        const AdminHomePage(),
        const AdminPgsPage(),
        const AdminApprovalsPage(),
        const AdminRevenuePage(),
      ],
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.apartment_outlined),
          selectedIcon: Icon(Icons.apartment),
          label: 'PGs',
        ),
        NavigationDestination(
          icon: const Icon(Icons.fact_check_outlined),
          selectedIcon: const Icon(Icons.fact_check),
          label: 'Approvals',
        ),
        const NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'Revenue',
        ),
      ],
    );
  }
}
