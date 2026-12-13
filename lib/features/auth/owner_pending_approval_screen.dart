import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class OwnerPendingApprovalScreen extends ConsumerWidget {
  const OwnerPendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(ownerApplicationStatusProvider);
    final rejected = status == OwnerApplicationStatus.rejected;
    final application = ref
        .watch(ownerApplicationsProvider)
        .where((item) => item.ownerId == ref.watch(authProvider)?.phone)
        .firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFD),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: (rejected ? AppColors.vacant : AppColors.primary)
                          .withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      rejected
                          ? Icons.cancel_outlined
                          : Icons.hourglass_top_rounded,
                      size: 42,
                      color: rejected ? AppColors.vacant : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    rejected
                        ? 'Application needs attention'
                        : 'Application pending approval',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    rejected
                        ? 'Super Admin did not approve this application.'
                        : 'Your owner application is being reviewed. You can use the app again after approval.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (application?.reviewNote case final note?) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.vacant.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Review note: $note',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Application status',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rejected ? 'Rejected' : 'Pending approval',
                          style: TextStyle(
                            color: rejected ? AppColors.vacant : AppColors.due,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Demo-only approval is stored on this device. It is not server-side security.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => ref.read(authProvider.notifier).logout(),
                      child: const Text('Sign out'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
