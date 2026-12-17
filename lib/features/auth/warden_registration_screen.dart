import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/models/warden_invitation.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:pgpulse/screens/profile/legal_document_screen.dart';

class WardenRegistrationScreen extends ConsumerStatefulWidget {
  const WardenRegistrationScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<WardenRegistrationScreen> createState() =>
      _WardenRegistrationScreenState();
}

class _WardenRegistrationScreenState
    extends ConsumerState<WardenRegistrationScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _pg;
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _termsAccepted = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final invitation = ref
        .read(wardenInvitationsProvider)
        .where((item) => item.token == widget.token)
        .firstOrNull;
    _name = TextEditingController(text: invitation?.name ?? '');
    _phone = TextEditingController(text: invitation?.phone ?? '');
    _email = TextEditingController(text: invitation?.email ?? '');
    final pgName = invitation == null
        ? ''
        : ref
                  .read(ownerPgsProvider)
                  .where((item) => item.id == invitation.pgId)
                  .firstOrNull
                  ?.name ??
              '';
    _pg = TextEditingController(text: pgName);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _pg.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final invitation = ref
        .read(wardenInvitationsProvider)
        .where((item) => item.token == widget.token)
        .firstOrNull;
    if (invitation == null ||
        invitation.effectiveStatus != WardenInvitationStatus.pending) {
      setState(() => _error = _invitationError(invitation));
      return;
    }
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }
    if (_confirmPassword.text != password) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    if (!_termsAccepted) {
      setState(() => _error = 'Accept the terms to activate your account.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = await DemoAccountDraft.create(
        name: invitation.name,
        email: invitation.email,
        phone: invitation.phone,
        password: password,
        wardenRegistration: true,
      );
      await ref
          .read(authProvider.notifier)
          .registerInvitedWarden(draft, invitationToken: widget.token);
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invitation = ref
        .watch(wardenInvitationsProvider)
        .where((item) => item.token == widget.token)
        .firstOrNull;
    if (invitation == null ||
        invitation.effectiveStatus != WardenInvitationStatus.pending) {
      return Scaffold(
        appBar: AppBar(title: const Text('Warden Registration')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _invitationError(invitation),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Warden Registration')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          Text(
            'Complete your Warden account',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Your Owner supplied these details. Create a password to activate your account.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Warden Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Mobile Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Email Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pg,
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Assigned PG'),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Create Password'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmPassword,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm Password'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _termsAccepted,
            onChanged: (value) =>
                setState(() => _termsAccepted = value == true),
            title: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('I accept the '),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LegalDocumentScreen(
                        document: LegalDocument.terms,
                      ),
                    ),
                  ),
                  child: const Text('Terms & Conditions'),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Activate Account',
            busy: _busy,
            onPressed: _activate,
          ),
        ],
      ),
    );
  }

  String _invitationError(WardenInvitation? invitation) {
    if (invitation == null) {
      return 'This Warden invitation link is invalid.';
    }
    if (invitation.effectiveStatus == WardenInvitationStatus.expired) {
      return 'This Warden invitation has expired.';
    }
    if (invitation.effectiveStatus == WardenInvitationStatus.accepted) {
      return 'This Warden invitation has already been used.';
    }
    return 'This Warden invitation is not available.';
  }
}
