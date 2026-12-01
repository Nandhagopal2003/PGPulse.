import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';

class RoleSelectScreen extends ConsumerWidget {
  const RoleSelectScreen({super.key, required this.phone});

  final String phone;

  Future<void> _choose(WidgetRef ref, UserRole role) {
    return ref
        .read(authProvider.notifier)
        .login(AppUser(name: role.label, phone: phone, role: role));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthScaffold(
      title: 'How will you use PGPulse?',
      subtitle: 'Choose the account type that fits you.',
      child: Column(
        children: [
          for (final role in publicSignupRoles) ...[
            _RoleCard(
              icon: role == UserRole.tenant
                  ? Icons.person_rounded
                  : Icons.apartment_rounded,
              title: role == UserRole.tenant
                  ? 'I am looking for a PG'
                  : 'I own or manage a PG',
              subtitle: role == UserRole.tenant
                  ? 'Explore verified stays and book a bed'
                  : 'Manage beds, rent and residents',
              onTap: () => _choose(ref, role),
            ),
            if (role != publicSignupRoles.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
