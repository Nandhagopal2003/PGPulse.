import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';

class RoleSelectScreen extends ConsumerStatefulWidget {
  const RoleSelectScreen({super.key, required this.phone, this.signup});

  final String phone;
  final DemoAccountDraft? signup;

  @override
  ConsumerState<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends ConsumerState<RoleSelectScreen> {
  UserRole? _selected;
  bool _busy = false;
  String? _error;

  Future<void> _choose() async {
    final role = _selected;
    if (role == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    if (role == UserRole.owner && widget.signup != null) {
      if (mounted) {
        await Navigator.of(
          context,
        ).pushNamed(AuthRoutes.ownerProfile, arguments: widget.signup);
      }
      if (mounted) setState(() => _busy = false);
      return;
    }
    final account =
        widget.signup?.toAccount(role) ??
        DemoAccount(phone: widget.phone, name: role.label, role: role);
    try {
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
      title: 'Select your Role',
      subtitle: '',
      child: Column(
        children: [
          const SizedBox(height: 8),
          _RoleCard(
            key: const ValueKey('role-tenant'),
            title: 'PG User / Tenant',
            icon: Icons.support_agent_rounded,
            accent: const Color(0xFFE86A70),
            selected: _selected == UserRole.tenant,
            onTap: () => setState(() => _selected = UserRole.tenant),
          ),
          const SizedBox(height: 18),
          _RoleCard(
            key: const ValueKey('role-owner'),
            title: 'PG Owner',
            icon: Icons.badge_rounded,
            accent: const Color(0xFF2F7D74),
            selected: _selected == UserRole.owner,
            onTap: () => setState(() => _selected = UserRole.owner),
          ),
          const SizedBox(height: 28),
          if (_error != null) ...[
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: const Color(0xFFDC2626)),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton(
              onPressed: _selected == null || _busy ? null : _choose,
              style: FilledButton.styleFrom(
                backgroundColor: _selected == null
                    ? const Color(0xFFB7B7B7)
                    : const Color(0xFF111111),
                foregroundColor: Colors.white,
              ),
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
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 208,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              left: 18,
              right: 18,
              bottom: 52,
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
            ),
            Positioned(
              bottom: 44,
              left: 0,
              right: 0,
              child: Icon(icon, size: 92, color: accent),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 12,
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: Colors.white,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
