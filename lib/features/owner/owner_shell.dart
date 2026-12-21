import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/features/owner/beds_page.dart';
import 'package:pgpulse/features/owner/owner_home_page.dart';
import 'package:pgpulse/features/owner/profile_page.dart';
import 'package:pgpulse/features/owner/rent_page.dart';
import 'package:pgpulse/features/owner/tenants_page.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/owner_profile_setup_screen.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/screens/profile/notifications_screen.dart';

class OwnerShell extends ConsumerStatefulWidget {
  const OwnerShell({super.key});

  @override
  ConsumerState<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends ConsumerState<OwnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final pg = ref.watch(currentOwnerPgProvider);
    final pgs = ref.watch(currentOwnerPgsProvider);
    final profileComplete = ref.watch(approvedOwnerProfileCompleteProvider);
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Owner';
    final initial = name.substring(0, 1).toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: _IndexTitle(
          index: _index,
          pgName: pg.name,
          city: pg.area,
          pgs: pgs,
          onPgChanged: (id) =>
              ref.read(selectedOwnerPgIdProvider.notifier).select(id),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationsScreen(),
              ),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Profile',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => profileComplete
                      ? const ProfilePage()
                      : const OwnerProfileSetupScreen(),
                ),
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
      ),
      body: IndexedStack(
        index: _index,
        children: const [
          OwnerHomePage(),
          BedsPage(),
          TenantsPage(),
          RentPage(),
        ],
      ),
      bottomNavigationBar: Theme(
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
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.apartment_outlined),
              selectedIcon: Icon(Icons.apartment),
              label: 'PG',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Tenants',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Bills',
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexTitle extends StatelessWidget {
  const _IndexTitle({
    required this.index,
    required this.pgName,
    required this.city,
    required this.pgs,
    required this.onPgChanged,
  });

  final int index;
  final String pgName;
  final String city;
  final List<Pg> pgs;
  final ValueChanged<String> onPgChanged;

  @override
  Widget build(BuildContext context) {
    if (index == 0) {
      return PopupMenuButton<String>(
        tooltip: 'Switch PG',
        onSelected: onPgChanged,
        itemBuilder: (_) => [
          for (final pg in pgs)
            PopupMenuItem<String>(value: pg.id, child: Text(pg.name)),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(pgName, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (pgs.length > 1) ...[
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down, size: 18),
            ],
          ],
        ),
      );
    }
    return Text(switch (index) {
      1 => 'PG',
      2 => 'Tenants',
      _ => 'Bills',
    });
  }
}
