import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/tenant/bookings_page.dart';
import 'package:pgpulse/features/tenant/explore_page.dart';
import 'package:pgpulse/features/tenant/my_stay_page.dart';
import 'package:pgpulse/features/tenant/tenant_profile_page.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';

class TenantShell extends ConsumerWidget {
  const TenantShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tenantTabProvider);
    return RoleShell(
      selectedIndex: index,
      onSelected: (value) => ref.read(tenantTabProvider.notifier).select(value),
      pages: const [
        ExplorePage(),
        BookingsPage(),
        MyStayPage(),
        TenantProfilePage(),
      ],
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.search),
          selectedIcon: Icon(Icons.search),
          label: 'Explore',
        ),
        NavigationDestination(
          icon: Icon(Icons.event_available_outlined),
          selectedIcon: Icon(Icons.event_available),
          label: 'Bookings',
        ),
        NavigationDestination(
          icon: Icon(Icons.home_work_outlined),
          selectedIcon: Icon(Icons.home_work),
          label: 'My Stay',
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
