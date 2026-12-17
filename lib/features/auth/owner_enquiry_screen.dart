import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class OwnerEnquiryScreen extends StatelessWidget {
  const OwnerEnquiryScreen({super.key});

  static const _formUrl =
      'https://docs.google.com/forms/d/e/1FAIpQLSc_AaXpCL8520LOK--08L1Jj8iqfv5LYpim6vM1GBlphstC8Q/viewform';
  static const _whatsappUrl = 'https://wa.me/917904603620';
  static const _email = 'nandhagopal3710@gmail.com';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Are you a PG Owner?')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'Are you a PG Owner?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Register your PG with PGPulse and explore a smarter way to manage your accommodation.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _open(
              context,
              Uri.parse(_formUrl),
              'Could not open the PG application form.',
            ),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('Apply to List Your PG'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _open(
              context,
              Uri.parse(_whatsappUrl),
              'Could not open WhatsApp.',
            ),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Contact via WhatsApp'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _open(
              context,
              Uri(scheme: 'mailto', path: _email),
              'Could not open your email app.',
            ),
            icon: const Icon(Icons.email_outlined),
            label: const Text('Contact via Email'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card,
            child: const Text(
              'Submitting the form sends an enquiry only. PGPulse will review your application before any Owner account is activated.',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri, String errorMessage) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    }
  }
}
