import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';
import 'package:pgpulse/core/widgets/status_chip.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/stay_math.dart';

class BookingsPage extends ConsumerWidget {
  const BookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(authProvider)?.phone;
    final today = DateTime.now();
    final mine = [
      for (final booking in ref.watch(bookingsProvider))
        if (booking.phone == phone) booking,
    ];
    if (mine.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.event_available_outlined,
          title: 'No bookings yet',
          message: 'Request a bed from Explore and it will show up here.',
        ),
      );
    }

    final groups = <BookingWhen, List<Booking>>{
      for (final when in BookingWhen.values) when: [],
    };
    for (final booking in mine) {
      groups[bookingWhen(booking, today)]!.add(booking);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final when in BookingWhen.values)
          if (groups[when]!.isNotEmpty) ...[
            Text(_title(when), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final booking in groups[when]!) ...[
              _BookingCard(booking: booking),
              const SizedBox(height: 12),
            ],
          ],
      ],
    );
  }

  String _title(BookingWhen when) {
    return switch (when) {
      BookingWhen.upcoming => 'Upcoming',
      BookingWhen.active => 'Active',
      BookingWhen.past => 'Past',
    };
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final color = switch (booking.status) {
      BookingStatus.requested => const Color(0xFFB45309),
      BookingStatus.confirmed => AppColors.paid,
      BookingStatus.cancelled => AppColors.textMuted,
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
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
              const SizedBox(width: 8),
              StatusChip(label: booking.status.label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            booking.bedCode == null
                ? booking.sharing.cardLabel
                : 'Bed ${booking.bedCode} · ${booking.sharing.cardLabel}',
          ),
          Text(
            booking.checkOut == null
                ? '${formatInr(booking.rent)} / month'
                : '${formatInr(booking.rent)} rent',
          ),
          Text(
            booking.checkOut == null
                ? 'Move in ${formatDate(booking.moveIn)}'
                : '${formatDate(booking.moveIn)} – ${formatDate(booking.checkOut!)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
