import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:pgpulse/features/warden/warden_style.dart';

class WardenProfilePage extends ConsumerWidget {
  const WardenProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    ref.watch(staffProvider);
    final staff = currentWardenAssignment(ref);
    final building =
        ref
            .watch(ownerPgsProvider)
            .where((pg) => pg.id == staff?.pgId)
            .firstOrNull
            ?.name ??
        staff?.building ??
        'No assigned PG';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const LimitedAccessNote(),
        const SizedBox(height: 12),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/brand/PGPulse_app_icon_512.png',
              width: 72,
              height: 72,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          user?.name ?? 'Warden',
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        _Line(label: 'Phone', value: formatPhone(user?.phone ?? '')),
        const SizedBox(height: 8),
        _Line(label: 'PG', value: building),
        const SizedBox(height: 8),
        const _Line(label: 'Role', value: 'Warden'),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            backgroundColor: AppColors.text,
          ),
          onPressed: () => confirmAndLogout(context, ref),
          child: const Text(
            'Log out',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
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
