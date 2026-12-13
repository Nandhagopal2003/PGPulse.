import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/tenant/tenant_profile_setup_page.dart';
import 'package:pgpulse/screens/profile/legal_document_screen.dart';

abstract final class TenantSettingsKeys {
  static const notifications = 'tenant_settings_notifications';
  static const shareProfile = 'tenant_settings_share_profile';
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _notifications;
  late bool _shareProfile;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final preferences = ref.read(sharedPreferencesProvider);
    _notifications =
        preferences.getBool(TenantSettingsKeys.notifications) ?? true;
    _shareProfile =
        preferences.getBool(TenantSettingsKeys.shareProfile) ?? true;
    _ready = true;
  }

  Future<void> _setNotifications(bool value) async {
    setState(() => _notifications = value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(TenantSettingsKeys.notifications, value);
  }

  Future<void> _setShareProfile(bool value) async {
    setState(() => _shareProfile = value);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(TenantSettingsKeys.shareProfile, value);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Notifications', style: Theme.of(context).textTheme.titleLarge),
          SwitchListTile(
            value: _notifications,
            onChanged: _setNotifications,
            title: const Text('Stay notifications'),
            subtitle: const Text(
              'Show complaint, booking and leave updates in this app.',
            ),
          ),
          const SizedBox(height: 16),
          Text('Privacy', style: Theme.of(context).textTheme.titleLarge),
          SwitchListTile(
            value: _shareProfile,
            onChanged: _setShareProfile,
            title: const Text('Share profile with owners'),
            subtitle: const Text(
              'Allow owners to use your profile details for a stay.',
            ),
          ),
          const SizedBox(height: 16),
          Text('Account', style: Theme.of(context).textTheme.titleLarge),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Edit profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TenantProfileSetupPage(),
                ),
              );
            },
          ),
          const Divider(),
          Text('Legal', style: Theme.of(context).textTheme.titleLarge),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms & Conditions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLegalDocument(LegalDocument.terms),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openLegalDocument(LegalDocument.privacy),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.vacant),
            title: const Text(
              'Sign out',
              style: TextStyle(color: AppColors.vacant),
            ),
            onTap: () => confirmAndLogout(context, ref),
          ),
        ],
      ),
    );
  }

  void _openLegalDocument(LegalDocument document) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LegalDocumentScreen(document: document),
      ),
    );
  }
}
