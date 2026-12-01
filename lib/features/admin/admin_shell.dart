import 'package:flutter/material.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/admin/admin_home_page.dart';
import 'package:pgpulse/features/admin/admin_pgs_page.dart';
import 'package:pgpulse/features/admin/admin_profile_page.dart';
import 'package:pgpulse/features/admin/admin_revenue_page.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleShell(
      pages: [
        AdminHomePage(),
        AdminPgsPage(),
        AdminRevenuePage(),
        AdminProfilePage(),
      ],
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.fact_check_outlined),
          selectedIcon: Icon(Icons.fact_check),
          label: 'Queue',
        ),
        NavigationDestination(
          icon: Icon(Icons.apartment_outlined),
          selectedIcon: Icon(Icons.apartment),
          label: 'PGs',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'Revenue',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
