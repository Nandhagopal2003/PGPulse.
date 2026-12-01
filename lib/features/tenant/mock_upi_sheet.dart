import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';

const upiApps = <(String, Color)>[
  ('GPay', Color(0xFF1A73E8)),
  ('PhonePe', Color(0xFF5F259F)),
  ('Paytm', Color(0xFF00BAF2)),
];

/// Returns the chosen UPI app after a mock payment, or null if dismissed.
Future<String?> showMockUpiSheet(
  BuildContext context, {
  required int amount,
  required String title,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _MockUpiSheet(amount: amount, title: title),
  );
}

class _MockUpiSheet extends StatefulWidget {
  const _MockUpiSheet({required this.amount, required this.title});

  final int amount;
  final String title;

  @override
  State<_MockUpiSheet> createState() => _MockUpiSheetState();
}

class _MockUpiSheetState extends State<_MockUpiSheet> {
  String _app = 'GPay';
  bool _paying = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            formatInr(widget.amount),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Mock UPI payment. No money moves.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final app in upiApps) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: app.$2,
                child: Text(
                  app.$1.characters.first,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(app.$1),
              trailing: Icon(
                _app == app.$1
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: _app == app.$1 ? AppColors.primary : AppColors.textMuted,
              ),
              onTap: _paying ? null : () => setState(() => _app = app.$1),
            ),
          ],
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Pay ${formatInr(widget.amount)}',
            busy: _paying,
            onPressed: _pay,
          ),
        ],
      ),
    );
  }

  Future<void> _pay() async {
    setState(() => _paying = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(_app);
  }
}
