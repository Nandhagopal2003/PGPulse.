import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class MyStayPage extends ConsumerWidget {
  const MyStayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider)?.phone;
    final stays = [
      for (final booking in ref.watch(bookingsProvider))
        if (booking.phone == phone && booking.status == BookingStatus.confirmed)
          booking,
    ];

    if (stays.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.home_work_outlined,
          title: 'My Stay',
          message: 'Your bed, rent and complaints will show here.',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: stays.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final stay = stays[index];
        final dates = stay.checkOut == null
            ? 'Move in ${formatDate(stay.moveIn)}'
            : '${formatDate(stay.moveIn)} – ${formatDate(stay.checkOut!)}';
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stay.pgName, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                stay.bedCode == null
                    ? stay.sharing.cardLabel
                    : 'Bed ${stay.bedCode} · ${stay.sharing.cardLabel}',
              ),
              Text(dates),
              Text('${formatInr(stay.rent)} rent'),
              if (stay.id.startsWith('PGP-'))
                Text(
                  stay.id,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.primary),
                ),
            ],
          ),
        );
      },
    );
  }
}
