import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/auth/role_switcher.dart';
import 'package:pgpulse/features/tenant/pg_detail_page.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/features/tenant/tenant_profile_photo.dart';
import 'package:pgpulse/features/tenant/tenant_profile_setup_page.dart';

class TenantProfilePage extends ConsumerWidget {
  const TenantProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final profile = ref.watch(tenantExperienceProvider).profile;
    final photo = tenantProfilePhotoImage(profile?.photoPath);
    final savedIds = ref.watch(savedPgsProvider);
    final saved = [
      for (final pg in ref.watch(listingsProvider))
        if (savedIds.contains(pg.id)) pg,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.background,
            backgroundImage: photo,
            child: photo == null
                ? const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                    size: 42,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          profile?.fullName ?? user?.name ?? 'Tenant',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card,
          child: Column(
            children: [
              _DetailRow(label: 'Phone', value: formatPhone(user?.phone ?? '')),
              const SizedBox(height: 8),
              _DetailRow(label: 'Role', value: user?.role.label ?? 'Tenant'),
              if (profile?.email != null) ...[
                const SizedBox(height: 8),
                _DetailRow(label: 'Email', value: profile!.email!),
              ],
              if (profile?.preferredCity.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                _DetailRow(
                  label: 'Preferred city',
                  value: profile!.preferredCity,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TenantProfileSetupPage(),
              ),
            );
          },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit profile'),
        ),
        const SizedBox(height: 8),
        Text(
          'Profile details are stored on this device only.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        Text('Saved PGs', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (saved.isEmpty)
          const EmptyState(
            icon: Icons.favorite_border,
            title: 'No saved PGs',
            message: 'Save a PG from Explore and it will show here.',
          )
        else
          for (final pg in saved) ...[
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                title: Text(pg.name),
                subtitle: Text(
                  '${pg.area} · ${formatInr(pg.priceFrom)} / month',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PgDetailPage(pgId: pg.id),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => _switchRole(context, ref),
          child: const Text('Switch role'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => confirmAndLogout(context, ref),
          child: const Text('Log out'),
        ),
      ],
    );
  }

  Future<void> _switchRole(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Switch role?'),
        content: const Text(
          'This signs in as another demo account on this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await showDemoRoleSwitcher(context, ref);
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
