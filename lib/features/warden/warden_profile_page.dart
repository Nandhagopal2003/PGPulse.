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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(
              (user?.name.isNotEmpty == true ? user!.name.substring(0, 1) : 'W')
                  .toUpperCase(),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            user?.name ?? 'Warden',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 6),
        const Center(
          child: StatusChip(label: 'Warden', color: AppColors.primary),
        ),
        const SizedBox(height: 16),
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
              _Line(label: 'Phone', value: formatPhone(user?.phone ?? '')),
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
          label: const Text('Log out'),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.text, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
