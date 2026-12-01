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
import 'package:pgpulse/data/models/staff_member.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/auth/role_switcher.dart';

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
    final pg = ref.watch(ownerPgProvider);
    final plan = ref.watch(planProvider);
    final staff = ref.watch(staffProvider);
    final occupied = ref
        .watch(ownerBedsProvider)
        .where((bed) => bed.status != BedStatus.vacant)
        .length;

    return ListView(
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
            'Long-press the logo to switch the demo role.',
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
              Text(pg.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(pg.address, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                '${pg.area} · ${pg.floors} floors · $occupied of ${pg.totalBeds} beds filled',
                style: Theme.of(context).textTheme.bodySmall,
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
        _PlanCard(pro: plan == PgPlan.pro, onUpgrade: () => _upgrade(context)),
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
              label: const Text('Add'),
            ),
          ],
        ),
        if (staff.isEmpty)
          const EmptyState(
            icon: Icons.badge_outlined,
            title: 'No wardens',
            message: 'Add a warden with a name, phone and building.',
          )
        else
          for (final member in staff) ...[
            _StaffTile(
              member: member,
              onRemove: () => _removeStaff(context, member),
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
                'A PG management demo for owners in Chennai. Free plan covers one building of up to 30 beds.',
              ),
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

  Future<void> _addWarden(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _AddWardenSheet(),
    );
  }

  Future<void> _removeStaff(BuildContext context, StaffMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Remove ${member.name}?'),
          content: const Text('They will lose warden access in this demo.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      ref.read(staffProvider.notifier).remove(member.id);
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
        'assets/brand/pgpulse_mark_white.png',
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
                : 'Up to 30 beds in one building.',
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
  const _StaffTile({required this.member, required this.onRemove});

  final StaffMember member;
  final VoidCallback onRemove;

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
                  '${formatPhone(member.phone)} · ${member.building}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove ${member.name}',
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline),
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
  final _building = TextEditingController(text: "Sri Balaji Men's PG");
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _building.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final building = _building.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Enter the warden name.');
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    if (building.isEmpty) {
      setState(() => _error = 'Enter the building.');
      return;
    }
    ref
        .read(staffProvider.notifier)
        .add(name: name, phone: phone, building: building);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.number,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Phone',
              prefixText: '+91 ',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _building,
            decoration: const InputDecoration(labelText: 'Building'),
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
          PrimaryButton(label: 'Save warden', onPressed: _save),
        ],
      ),
    );
  }
}
