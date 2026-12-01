import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';

Future<void> showDemoRoleSwitcher(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kDebugMode ? 'Switch demo role' : 'Switch role',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              kDebugMode
                  ? 'Opens that account on this phone. Nothing is sent online.'
                  : 'Switch between the public roles on this device.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            for (final account in demoAccountsFor(includeInternal: kDebugMode))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    account.name.characters.first.toUpperCase(),
                    style: const TextStyle(color: AppColors.primary),
                  ),
                ),
                title: Text(account.name),
                subtitle: Text('${account.role.label} · ${account.phone}'),
                onTap: () {
                  Navigator.of(context).pop();
                  ref
                      .read(authProvider.notifier)
                      .login(
                        AppUser(
                          name: account.name,
                          phone: account.phone,
                          role: account.role,
                        ),
                      );
                },
              ),
          ],
        ),
      );
    },
  );
}
