import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:url_launcher/url_launcher.dart';

class WardenProfilePage extends ConsumerWidget {
  const WardenProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    ref.watch(staffProvider);
    final staff = currentWardenAssignment(ref);
    final building = ref
        .watch(ownerPgsProvider)
        .where((pg) => pg.id == staff?.pgId)
        .firstOrNull;
    final pgName = building?.name ?? staff?.building ?? 'No assigned PG';
    final account = ref
        .watch(demoAccountsProvider)
        .where((item) => item.phone == user?.phone)
        .firstOrNull;
    final email = account?.email?.trim().isNotEmpty == true
        ? account!.email!
        : staff?.email ?? 'Not available';
    final initial =
        (user?.name.isNotEmpty == true ? user!.name.substring(0, 1) : 'W')
            .toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Warden Profile'),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    initial,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? 'Warden',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                const StatusChip(label: 'Warden', color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Warden details',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                _ProfileInfoRow(
                  icon: Icons.person_outline,
                  label: 'Name',
                  value: user?.name ?? 'Warden',
                ),
                _ProfileInfoRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: email,
                ),
                _ProfileInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: formatPhone(user?.phone ?? ''),
                ),
                const _ProfileInfoRow(
                  icon: Icons.badge_outlined,
                  label: 'Role',
                  value: 'Warden',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assigned PG',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(pgName, style: Theme.of(context).textTheme.titleMedium),
                if (building?.address.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    building!.address,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (building?.ownerPhone?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri(scheme: 'tel', path: '+91${building!.ownerPhone}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.call),
                    label: const Text('Call Owner'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => confirmAndLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.vacant,
              side: const BorderSide(color: AppColors.vacant),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
