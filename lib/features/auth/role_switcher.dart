import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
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
      final accounts = demoAccountsFor(
        includeInternal: kDebugMode,
        accounts: ref.read(demoAccountsProvider),
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kDebugMode ? 'Switch demo account' : 'Switch account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              kDebugMode
                  ? 'Opens an existing trusted demo account. Nothing is sent online.'
                  : 'Opens an existing account on this device.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            for (final account in accounts)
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
                  ref.read(authProvider.notifier).login(account.toAppUser());
                },
              ),
          ],
        ),
      );
    },
  );
}
