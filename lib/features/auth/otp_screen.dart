import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/constants/app_constants.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, this.signup});

  final String phone;
  final DemoAccountDraft? signup;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _controller.text.trim();
    if (code != AppConstants.demoOtp) {
      setState(() {
        _error =
            'That code is not right. Use ${AppConstants.demoOtp} for the demo.';
      });
      return;
    }

    if (widget.signup != null) {
      if (widget.signup!.wardenRegistration) {
        setState(() {
          _error = null;
          _busy = true;
        });
        try {
          await ref
              .read(authProvider.notifier)
              .registerInvitedWarden(widget.signup!);
        } on StateError catch (error) {
          if (mounted) setState(() => _error = error.message);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
        return;
      }
      await Navigator.of(
        context,
      ).pushNamed(AuthRoutes.role, arguments: widget.signup);
      return;
    }

    final demo = demoAccountFor(
      widget.phone,
      includeInternal: kDebugMode,
      accounts: ref.read(demoAccountsProvider),
    );
    if (demo != null) {
      setState(() => _busy = true);
      try {
        await ref.read(authProvider.notifier).login(demo.toAppUser());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    setState(
      () => _error = 'No local account uses this phone. Choose Sign up first.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = _controller.text;
    return AuthScaffold(
      title: 'Verification Code',
      subtitle: 'Demo code ${AppConstants.demoOtp}. No SMS is sent.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: Stack(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 6; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _OtpBox(
                          digit: i < code.length ? code[i] : '',
                          filled: i < code.length,
                        ),
                      ),
                    ],
                  ],
                ),
                TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  showCursor: false,
                  enableSuggestions: false,
                  style: const TextStyle(color: Colors.transparent),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _verify(),
                ),
              ],
            ),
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
          Text(
            'Code resend in :  00 : 12',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF777777),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Verify',
            busy: _busy,
            onPressed: _verify,
            backgroundColor: const Color(0xFF111111),
          ),
        ],
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({required this.digit, required this.filled});

  final String digit;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: filled ? AppColors.primary : AppColors.border,
          width: filled ? 1.6 : 1,
        ),
      ),
      child: Text(digit, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}
