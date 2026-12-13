import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';

class OwnerProfileSetupScreen extends ConsumerStatefulWidget {
  const OwnerProfileSetupScreen({super.key, required this.draft});

  final DemoAccountDraft draft;

  @override
  ConsumerState<OwnerProfileSetupScreen> createState() =>
      _OwnerProfileSetupScreenState();
}

class _OwnerProfileSetupScreenState
    extends ConsumerState<OwnerProfileSetupScreen> {
  late final TextEditingController _nameController;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.draft.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Enter your full name.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = DemoAccountDraft(
        name: name,
        email: widget.draft.email,
        phone: widget.draft.phone,
        passwordSalt: widget.draft.passwordSalt,
        passwordHash: widget.draft.passwordHash,
      );
      final account = draft.toAccount(UserRole.owner);
      await ref.read(demoAccountsProvider.notifier).add(account);
      await ref.read(authProvider.notifier).login(account.toAppUser());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Set up your owner profile',
      subtitle: 'Confirm your details before managing your PG.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('owner-profile-name'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: false,
            decoration: InputDecoration(
              labelText: 'Email',
              prefixIcon: const Icon(Icons.email_outlined),
              hintText: widget.draft.email,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: false,
            decoration: InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: const Icon(Icons.phone_outlined),
              hintText: widget.draft.phone,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Continue'),
          ),
        ],
      ),
    );
  }
}
