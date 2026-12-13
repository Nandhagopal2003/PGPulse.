import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';
import 'package:pgpulse/screens/explore/explore_screen.dart';
import 'package:pgpulse/screens/home/home_screen.dart';
import 'package:pgpulse/screens/my_stay/my_stay_screen.dart';
import 'package:pgpulse/screens/profile/profile_menu.dart';
import 'package:pgpulse/screens/profile/support_screen.dart';

class TenantShell extends ConsumerWidget {
  const TenantShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tenantTabProvider);
    return Theme(
      data: Theme.of(context).copyWith(
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          height: 68,
          indicatorColor: const Color(0xFFCCE8E4),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.primary : const Color(0xFF5B6B67),
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? AppColors.primary : const Color(0xFF5B6B67),
              size: 24,
            );
          }),
        ),
      ),
      child: RoleShell(
        selectedIndex: index,
        onSelected: (value) =>
            ref.read(tenantTabProvider.notifier).select(value),
        appBarActions: const [TenantNotificationButton(), TenantAvatarButton()],
        pages: const [
          HomeScreen(),
          ExploreScreen(),
          MyStayScreen(),
          SupportScreen(),
        ],
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.search),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment),
            label: 'My Stay',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent),
            label: 'Support',
          ),
        ],
      ),
    );
  }
}
