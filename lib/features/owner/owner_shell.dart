import 'package:flutter/material.dart';
import 'package:pgpulse/core/widgets/role_shell.dart';
import 'package:pgpulse/features/owner/beds_page.dart';
import 'package:pgpulse/features/owner/profile_page.dart';
import 'package:pgpulse/features/owner/rent_page.dart';
import 'package:pgpulse/features/owner/tenants_page.dart';

class OwnerShell extends StatelessWidget {
  const OwnerShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleShell(
      pages: [BedsPage(), RentPage(), TenantsPage(), ProfilePage()],
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.bed_outlined),
          selectedIcon: Icon(Icons.bed),
          label: 'Beds',
        ),
        NavigationDestination(
          icon: Icon(Icons.bolt_outlined),
          selectedIcon: Icon(Icons.bolt),
          label: 'Rent & EB',
        ),
        NavigationDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups),
          label: 'Tenants',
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
