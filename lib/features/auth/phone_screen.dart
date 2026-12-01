import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _continue() {
    final phone = _controller.text.trim();
    final valid = RegExp(r'^[6-9]\d{9}$').hasMatch(phone);
    if (!valid) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    Navigator.of(context).pushNamed(AuthRoutes.otp, arguments: phone);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Your mobile number',
      subtitle: 'We will send a one-time password to sign you in.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '+91',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '98765 43210',
                    errorText: _error,
                  ),
                  onChanged: (_) {
                    if (_error != null) {
                      setState(() => _error = null);
                    }
                  },
                  onSubmitted: (_) => _continue(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Send OTP', onPressed: _continue),
        ],
      ),
    );
  }
}
