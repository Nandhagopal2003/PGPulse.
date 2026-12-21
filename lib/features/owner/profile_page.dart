import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/mock_data.dart';
import 'package:pgpulse/data/models/staff_member.dart';
import 'package:pgpulse/data/models/warden_invitation.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/features/auth/role_switcher.dart';
import 'package:pgpulse/features/warden/warden_store.dart';
import 'package:share_plus/share_plus.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final pg = ref.watch(currentOwnerPgProvider);
    final pgs = ref.watch(currentOwnerPgsProvider);
    final pgValue = pgs.any((building) => building.id == pg.id) ? pg.id : null;
    final plan = ref.watch(planProvider);
    final staff = ref.watch(staffProvider);
    final invitations = ref.watch(wardenInvitationsProvider);
    final activeRoomIds = ref
        .watch(roomsProvider)
        .where((room) => room.pgId == pg.id)
        .map((room) => room.id)
        .toSet();
    final occupied = ref
        .watch(ownerBedsProvider)
        .where((bed) => activeRoomIds.contains(bed.roomId))
        .where((bed) => bed.status != BedStatus.vacant)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Center(
            child: GestureDetector(
              onLongPress: kDebugMode
                  ? () => showDemoRoleSwitcher(context, ref)
                  : null,
              child: const _Logo(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user?.name ?? 'Owner',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (kDebugMode)
            Text(
              'Long-press the logo to switch the demo account.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your PG buildings',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  value: pgValue,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Active building',
                  ),
                  items: [
                    for (final building in pgs)
                      DropdownMenuItem(
                        value: building.id,
                        child: Text(
                          building.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) {
                    if (id != null) {
                      ref.read(selectedOwnerPgIdProvider.notifier).select(id);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Text(pg.name, style: Theme.of(context).textTheme.titleMedium),
                Text(pg.address, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  '${pg.area} · ${pg.floors} floors · $occupied of ${pg.totalBeds} beds filled',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _editPg(context, pg, isNew: false),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit PG'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _editPg(context, pg, isNew: true),
                      icon: const Icon(Icons.add),
                      label: const Text('Add PG'),
                    ),
                    if (pgs.length > 1)
                      IconButton(
                        tooltip: 'Remove active PG',
                        onPressed: () => _removePg(context, pg),
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: Row(
              children: [
                const Icon(
                  Icons.account_balance_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'UPI ID',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        AppConstants.ownerUpiId,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy UPI ID',
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: AppConstants.ownerUpiId),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('UPI ID copied.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _PlanCard(
            pro: plan == PgPlan.pro,
            onUpgrade: () => _upgrade(context),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Wardens',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: () => _addWarden(context),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add Warden'),
              ),
            ],
          ),
          if (staff.isEmpty)
            const EmptyState(
              icon: Icons.badge_outlined,
              title: 'No wardens',
              message: 'Invite a Warden to register for an assigned PG.',
            )
          else
            for (final member in staff) ...[
              _StaffTile(
                member: member,
                invitationStatus: invitations
                    .where(
                      (item) =>
                          item.phone == member.phone &&
                          item.email == member.email,
                    )
                    .firstOrNull
                    ?.effectiveStatus,
                building:
                    pgs
                        .where((building) => building.id == member.pgId)
                        .firstOrNull
                        ?.name ??
                    member.building,
                onEdit: () => _editStaff(context, member),
                onDeactivate: () => _deactivateStaff(context, member),
                onDelete: () => _removeStaff(context, member),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 16),
          Text('Settings', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text('Rent reminders'),
                subtitle: const Text('On this phone only'),
                value: _notifications,
                onChanged: (value) => setState(() => _notifications = value),
              ),
              ListTile(
                title: const Text('Language'),
                subtitle: const Text('English and Tamil reminders'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _info(
                  context,
                  'Language',
                  'Reminder previews can be switched between English and Tamil before they open WhatsApp.',
                ),
              ),
              ListTile(
                title: const Text('Help'),
                subtitle: const Text('Demo works fully offline'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _info(
                  context,
                  'Help',
                  'PGPulse on this phone uses saved demo data. No internet is required.',
                ),
              ),
              ListTile(
                title: const Text('About'),
                subtitle: const Text('PGPulse for Chennai PGs'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _info(
                  context,
                  'About PGPulse',
                  'A PG management demo for owners in Chennai. Add rooms and beds without a 30-bed limit.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt),
                title: const Text('Reset demo data'),
                subtitle: const Text(
                  'Clear local records and return to sample data',
                ),
                onTap: () => _resetDemoData(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => confirmAndLogout(context, ref),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.vacant),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  Future<void> _upgrade(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Upgrade to Pro ₹499/month'),
          content: const Text(
            'This demo unlocks the Pro card on this phone. No payment is taken.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Upgrade'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      ref.read(planProvider.notifier).upgrade();
    }
  }

  Future<void> _resetDemoData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'This clears saved PG, tenant, booking, Warden and other demo records on this phone, then signs you out. The built-in sample data will return. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await ref.read(localDataStoreProvider).clearAll();
      final preferences = ref.read(sharedPreferencesProvider);
      final accountsRemoved = await preferences.remove(demoAccountsStorageKey);
      if (!accountsRemoved) {
        throw StateError('Could not reset local demo accounts.');
      }
      await clearPersistedDemoSession(preferences);
      ref.invalidate(ownerBedsProvider);
      ref.invalidate(roomsProvider);
      ref.invalidate(ownerPgsProvider);
      ref.invalidate(selectedOwnerPgIdProvider);
      ref.invalidate(pgListingsProvider);
      ref.invalidate(tenantsProvider);
      ref.invalidate(complaintsProvider);
      ref.invalidate(planProvider);
      ref.invalidate(staffProvider);
      ref.invalidate(bookingsProvider);
      ref.invalidate(savedPgsProvider);
      ref.invalidate(rentLedgerProvider);
      ref.invalidate(payLaterProvider);
      ref.invalidate(gateLogProvider);
      ref.invalidate(visitorLogProvider);
      ref.invalidate(ebReadingsProvider);
      ref.invalidate(roomTasksProvider);
      ref.invalidate(demoAccountsProvider);
      ref.invalidate(authProvider);
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reset demo data: $error')),
        );
      }
    }
  }

  Future<void> _editPg(
    BuildContext context,
    Pg current, {
    required bool isNew,
  }) async {
    final owner = ref.read(authProvider)?.name ?? current.ownerName;
    final ownerPhone = ref.read(authProvider)?.phone ?? current.ownerPhone;
    final id = isNew
        ? 'pg_${DateTime.now().microsecondsSinceEpoch}'
        : current.id;
    final initial = isNew
        ? MockData.ownerPg.copyWith(
            id: id,
            name: '',
            area: '',
            address: '',
            ownerName: owner,
            ownerPhone: ownerPhone,
            ownerId: ownerPhone,
            floors: 1,
            totalBeds: 0,
            bedsAvailable: 0,
          )
        : current;
    final result = await showDialog<Pg>(
      context: context,
      builder: (context) => _PgEditorDialog(pg: initial),
    );
    if (result == null || !context.mounted) {
      return;
    }

    final saved = isNew
        ? ref.read(ownerPgsProvider.notifier).add(result)
        : ref.read(ownerPgsProvider.notifier).update(result);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? isNew
                    ? 'PG saved locally. Listing is pending demo review.'
                    : 'PG details updated.'
              : 'Unable to save. Free plan allows one PG; occupied rooms cannot be removed.',
        ),
      ),
    );
  }

  Future<void> _removePg(BuildContext context, Pg pg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${pg.name}?'),
        content: const Text(
          'A building with occupied beds cannot be removed. At least one PG must remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final removed = ref.read(ownerPgsProvider.notifier).remove(pg.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          removed
              ? '${pg.name} removed.'
              : 'This PG still has occupied beds or is the last building.',
        ),
      ),
    );
  }

  Future<void> _addWarden(BuildContext context) async {
    final invited = await showModalBottomSheet<WardenInvitation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _AddWardenSheet(),
    );
    if (invited == null || !context.mounted) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WardenInvitationDetailsSheet(invitation: invited),
    );
  }

  Future<void> _editStaff(BuildContext context, StaffMember member) async {
    final updated = await showDialog<StaffMember>(
      context: context,
      builder: (context) => _EditWardenDialog(member: member),
    );
    if (updated == null || !context.mounted) {
      return;
    }
    try {
      final saved = ref.read(staffProvider.notifier).update(updated);
      if (saved) {
        await ref
            .read(demoAccountsProvider.notifier)
            .renameWarden(updated.phone, updated.name);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(saved ? 'Warden updated.' : 'Unable to update.'),
          ),
        );
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not update: $error')));
      }
    }
  }

  Future<void> _deactivateStaff(
    BuildContext context,
    StaffMember member,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Deactivate ${member.name}?'),
          content: const Text(
            'Their local login credentials will be removed and they will lose access.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Deactivate'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref.read(demoAccountsProvider.notifier).removeWarden(member.phone);
      ref.read(staffProvider.notifier).update(member.copyWith(active: false));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${member.name} deactivated.')));
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not deactivate: $error')));
      }
    }
  }

  Future<void> _removeStaff(BuildContext context, StaffMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${member.name}?'),
        content: const Text(
          'Their assignment and local login will be deleted from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref.read(demoAccountsProvider.notifier).removeWarden(member.phone);
      ref.read(staffProvider.notifier).remove(member.id);
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not delete: $error')));
      }
    }
  }

  Future<void> _info(BuildContext context, String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Image.asset(
        'assets/brand/PGPulse_app_icon_512.png',
        width: 42,
        height: 42,
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.pro, required this.onUpgrade});

  final bool pro;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pro ? 'Pro plan' : 'Free plan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            pro
                ? 'Multi-building tools are unlocked in this demo.'
                : 'Unlimited rooms and beds.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (!pro) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upgrade to Pro ₹499/month',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const _Feature(text: 'Multi-building'),
                  const _Feature(text: 'Warden login'),
                  const _Feature(text: 'HRA receipts'),
                  const _Feature(text: 'Reports'),
                  const SizedBox(height: 12),
                  PrimaryButton(label: 'Upgrade to Pro', onPressed: onUpgrade),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.check, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _StaffTile extends StatelessWidget {
  const _StaffTile({
    required this.member,
    required this.invitationStatus,
    required this.building,
    required this.onEdit,
    required this.onDeactivate,
    required this.onDelete,
  });

  final StaffMember member;
  final WardenInvitationStatus? invitationStatus;
  final String building;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Text(
              member.name.characters.first.toUpperCase(),
              style: const TextStyle(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${member.email == null ? '' : '${member.email} · '}${formatPhone(member.phone)} · $building',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  switch (invitationStatus) {
                    WardenInvitationStatus.accepted => 'Registered',
                    WardenInvitationStatus.expired => 'Expired',
                    _ =>
                      member.registered ? 'Registered' : 'Pending Registration',
                  },
                  style: TextStyle(
                    color: invitationStatus == WardenInvitationStatus.expired
                        ? AppColors.vacant
                        : member.registered
                        ? AppColors.paid
                        : AppColors.due,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!member.active)
                  const Text(
                    'Deactivated',
                    style: TextStyle(color: AppColors.vacant, fontSize: 12),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Warden actions',
            onSelected: (action) {
              switch (action) {
                case 'edit':
                  onEdit();
                case 'deactivate':
                  onDeactivate();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Text('Edit assignment'),
              ),
              if (member.active)
                const PopupMenuItem(
                  value: 'deactivate',
                  child: Text('Deactivate'),
                ),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card,
      child: Column(children: children),
    );
  }
}

class _AddWardenSheet extends ConsumerStatefulWidget {
  const _AddWardenSheet();

  @override
  ConsumerState<_AddWardenSheet> createState() => _AddWardenSheetState();
}

class _AddWardenSheetState extends ConsumerState<_AddWardenSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  String? _pgId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pgId = ref.read(currentOwnerPgProvider).id;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final email = _email.text.trim().toLowerCase();
    final pg = ref
        .read(currentOwnerPgsProvider)
        .where((item) => item.id == _pgId)
        .firstOrNull;
    if (name.length < 2) {
      setState(() => _error = 'Enter the warden name.');
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid warden email address.');
      return;
    }
    if (pg == null) {
      setState(() => _error = 'Select an assigned PG.');
      return;
    }
    if (ref
        .read(demoAccountsProvider)
        .any(
          (account) =>
              account.phone == phone ||
              account.email?.trim().toLowerCase() == email,
        )) {
      setState(
        () => _error = 'An account already uses that email or mobile number.',
      );
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final added = ref
          .read(staffProvider.notifier)
          .invite(name: name, phone: phone, email: email, pgId: pg.id);
      if (added == null) {
        if (mounted) {
          setState(
            () => _error =
                'An invitation already uses that email or mobile number.',
          );
        }
        return;
      }
      if (mounted) {
        Navigator.of(context).pop(added);
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not save the invitation: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pgs = ref.watch(currentOwnerPgsProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Add warden', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Warden Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.number,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Mobile Number',
              prefixText: '+91 ',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _pgId,
            decoration: const InputDecoration(labelText: 'Assigned PG'),
            items: [
              for (final pg in pgs)
                DropdownMenuItem(value: pg.id, child: Text(pg.name)),
            ],
            onChanged: (value) => setState(() => _pgId = value),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save Invitation',
            busy: _busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _WardenInvitationDetailsSheet extends ConsumerWidget {
  const _WardenInvitationDetailsSheet({required this.invitation});

  final WardenInvitation invitation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pgName =
        ref
            .watch(ownerPgsProvider)
            .where((item) => item.id == invitation.pgId)
            .firstOrNull
            ?.name ??
        '';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'Warden invitation',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _InvitationDetail(label: 'Warden Name', value: invitation.name),
          _InvitationDetail(label: 'Mobile Number', value: invitation.phone),
          _InvitationDetail(label: 'Email Address', value: invitation.email),
          _InvitationDetail(label: 'Assigned PG', value: pgName),
          _InvitationDetail(
            label: 'Expires',
            value: invitation.expiresAt.toLocal().toString(),
          ),
          const SizedBox(height: 12),
          const Text('Invitation link'),
          const SizedBox(height: 4),
          SelectableText(invitation.invitationUrl),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Share Invitation',
            icon: Icons.share_outlined,
            onPressed: () => _share(context),
          ),
        ],
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'Activate your PGPulse Warden account: ${invitation.invitationUrl}',
          subject: 'PGPulse Warden invitation',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share the invitation.')),
        );
      }
    }
  }
}

class _InvitationDetail extends StatelessWidget {
  const _InvitationDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          Text(value),
        ],
      ),
    );
  }
}

class _EditWardenDialog extends ConsumerStatefulWidget {
  const _EditWardenDialog({required this.member});

  final StaffMember member;

  @override
  ConsumerState<_EditWardenDialog> createState() => _EditWardenDialogState();
}

class _EditWardenDialogState extends ConsumerState<_EditWardenDialog> {
  late final TextEditingController _name;
  late String _pgId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.member.name);
    _pgId = widget.member.pgId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pgs = ref.watch(currentOwnerPgsProvider);
    if (!pgs.any((pg) => pg.id == _pgId)) {
      _pgId = pgs.first.id;
    }
    return AlertDialog(
      title: Text('Edit ${widget.member.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _pgId,
            decoration: const InputDecoration(labelText: 'Assigned PG'),
            items: [
              for (final pg in pgs)
                DropdownMenuItem(value: pg.id, child: Text(pg.name)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _pgId = value);
              }
            },
          ),
          if (_error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.length < 2) {
              setState(() => _error = 'Enter the Warden name.');
              return;
            }
            final pg = pgs.firstWhere((item) => item.id == _pgId);
            Navigator.pop(
              context,
              widget.member.copyWith(
                name: name,
                pgId: pg.id,
                building: pg.name,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PgEditorDialog extends StatefulWidget {
  const _PgEditorDialog({required this.pg});

  final Pg pg;

  @override
  State<_PgEditorDialog> createState() => _PgEditorDialogState();
}

class _PgEditorDialogState extends State<_PgEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _area;
  late final TextEditingController _address;
  late final TextEditingController _price;
  late final TextEditingController _floors;
  late SharingType _sharing;
  late PgGender _gender;
  late bool _ac;
  late bool _food;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.pg.name);
    _area = TextEditingController(text: widget.pg.area);
    _address = TextEditingController(text: widget.pg.address);
    _price = TextEditingController(text: widget.pg.priceFrom.toString());
    _floors = TextEditingController(text: widget.pg.floors.toString());
    _sharing = widget.pg.sharing.first;
    _gender = widget.pg.gender;
    _ac = widget.pg.ac;
    _food = widget.pg.food;
  }

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _address.dispose();
    _price.dispose();
    _floors.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final area = _area.text.trim();
    final address = _address.text.trim();
    final price = int.tryParse(_price.text.trim());
    final floors = int.tryParse(_floors.text.trim());
    if (name.length < 3 || area.isEmpty || address.length < 8) {
      setState(() => _error = 'Enter a PG name, area and full address.');
      return;
    }
    if (price == null || price < 1000 || floors == null || floors < 1) {
      setState(() => _error = 'Enter a valid rent and floor count.');
      return;
    }
    Navigator.of(context).pop(
      widget.pg.copyWith(
        name: name,
        area: area,
        address: address,
        ownerName: widget.pg.ownerName,
        floors: floors,
        priceFrom: price,
        sharing: [_sharing],
        ac: _ac,
        food: _food,
        gender: _gender,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.pg.name.isEmpty ? 'Add PG building' : 'Edit PG'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'PG name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _area,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Area'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Full address'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _floors,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Floors'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Monthly rent from',
                      prefixText: '₹ ',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<SharingType>(
              value: _sharing,
              decoration: const InputDecoration(labelText: 'Sharing'),
              items: [
                for (final sharing in SharingType.values)
                  DropdownMenuItem(value: sharing, child: Text(sharing.label)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _sharing = value);
                }
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<PgGender>(
              value: _gender,
              decoration: const InputDecoration(labelText: 'For'),
              items: [
                for (final gender in PgGender.values)
                  DropdownMenuItem(value: gender, child: Text(gender.label)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _gender = value);
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Air conditioning'),
              value: _ac,
              onChanged: (value) => setState(() => _ac = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Food included'),
              value: _food,
              onChanged: (value) => setState(() => _food = value),
            ),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
