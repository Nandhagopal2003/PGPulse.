import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/warden/warden_complaints_page.dart';
import 'package:pgpulse/features/warden/warden_home_page.dart';
import 'package:pgpulse/features/warden/warden_profile_page.dart';
import 'package:pgpulse/features/warden/warden_requests_page.dart';
import 'package:pgpulse/features/warden/warden_rooms_page.dart';

class WardenShell extends ConsumerWidget {
  const WardenShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Warden';
    final initial = name.substring(0, 1).toUpperCase();

    return RoleShell(
      appBarActions: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WardenProfilePage()),
          ),
          child: const Text('Profile'),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WardenProfilePage(),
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
      pages: const [
        WardenHomePage(),
        WardenRoomsPage(),
        WardenComplaintsPage(),
        WardenRequestsPage(),
      ],
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Today',
        ),
        const NavigationDestination(
          icon: Icon(Icons.meeting_room_outlined),
          selectedIcon: Icon(Icons.meeting_room),
          label: 'Rooms',
        ),
        NavigationDestination(
          icon: const Icon(Icons.report_outlined),
          selectedIcon: const Icon(Icons.report),
          label: 'Complaints',
        ),
        NavigationDestination(
          icon: const Icon(Icons.assignment_outlined),
          selectedIcon: const Icon(Icons.assignment),
          label: 'Requests',
        ),
      ],
    );
  }
}
