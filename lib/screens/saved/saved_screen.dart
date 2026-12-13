import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/tenant/pg_detail_page.dart';
import 'package:pgpulse/screens/explore/pg_card.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedIds = ref.watch(savedPgsProvider);
    final saved = [
      for (final pg in ref.watch(listingsProvider))
        if (savedIds.contains(pg.id)) pg,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Saved PGs', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          '${saved.length} shortlisted',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        if (saved.isEmpty)
          const EmptyState(
            icon: Icons.favorite_border,
            title: 'No saved PGs',
            message: 'Tap the heart on a PG to shortlist it.',
          )
        else
          for (final (index, pg) in saved.indexed) ...[
            PgCard(
              pg: pg,
              showPgImage: index == 0,
              saved: true,
              onSave: () => ref.read(savedPgsProvider.notifier).toggle(pg.id),
              onOpen: () => _openPg(context, pg.id),
            ),
            const SizedBox(height: 16),
          ],
        if (saved.isNotEmpty) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => _showCompareTodo(context),
            child: const Text('Compare shortlisted PGs'),
          ),
        ],
      ],
    );
  }

  void _openPg(BuildContext context, String pgId) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PgDetailPage(pgId: pgId)));
  }

  void _showCompareTodo(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        // TODO: Connect comparison to the backend or local comparison flow.
        content: Text('PG comparison is not connected yet.'),
      ),
    );
  }
}
