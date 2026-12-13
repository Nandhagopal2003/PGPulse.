import 'package:flutter/material.dart';

enum LegalDocument { terms, privacy }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final title = switch (document) {
      LegalDocument.terms => 'Terms & Conditions',
      LegalDocument.privacy => 'Privacy Policy',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          Text(
            'Placeholder for the official PGPulse $title document.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          const Text(
            'The company document has not been supplied to this app yet. '
            'Replace this placeholder with the approved official document '
            'before publishing.',
          ),
        ],
      ),
    );
  }
}
