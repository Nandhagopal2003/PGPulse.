import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/warden/warden_complaints_page.dart';
import 'package:pgpulse/features/warden/warden_home_page.dart';
import 'package:pgpulse/features/warden/warden_profile_page.dart';
import 'package:pgpulse/features/warden/warden_rooms_page.dart';

class WardenShell extends StatelessWidget {
  const WardenShell({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        navigationBarTheme: base.navigationBarTheme.copyWith(
          height: 76,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primaryDark : AppColors.text,
            );
          }),
        ),
      ),
      child: const RoleShell(
        pages: [
          WardenHomePage(),
          WardenComplaintsPage(),
          WardenRoomsPage(),
          WardenProfilePage(),
        ],
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.report_outlined),
            selectedIcon: Icon(Icons.report),
            label: 'Complaints',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
