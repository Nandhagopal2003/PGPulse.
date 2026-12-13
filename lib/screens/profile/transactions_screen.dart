import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider)?.phone;
    final transactions = [
      for (final booking in ref.watch(bookingsProvider))
        if (booking.phone == phone) booking,
    ]..sort((a, b) => b.moveIn.compareTo(a.moveIn));

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions & Payments')),
      body: transactions.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No transactions',
              message: 'Booking and payment records will show here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: transactions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final booking = transactions[index];
                final color = switch (booking.status) {
                  BookingStatus.requested => const Color(0xFFB45309),
                  BookingStatus.confirmed => AppColors.paid,
                  BookingStatus.cancelled => AppColors.textMuted,
                };
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                booking.pgName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            StatusChip(
                              label: booking.status.label,
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          formatInr(booking.total),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: AppColors.primary),
                        ),
                        Text(
                          'Rent ${formatInr(booking.rent)} · Deposit ${formatInr(booking.deposit)} · Fee ${formatInr(booking.platformFee)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (booking.upiApp != null)
                          Text(
                            'Paid with ${booking.upiApp}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
