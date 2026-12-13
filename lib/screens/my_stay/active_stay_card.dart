import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';

Booking? findActiveStay(List<Booking> bookings, String? phone) {
  if (phone == null) return null;
  for (final booking in bookings) {
    if (booking.phone == phone && booking.status == BookingStatus.confirmed) {
      return booking;
    }
  }
  return null;
}

({String room, String bed}) roomAndBed(Booking stay) {
  final code = stay.bedCode;
  if (code == null || code.isEmpty) {
    return (room: '—', bed: '—');
  }
  if (code.length == 1) {
    return (room: '—', bed: code);
  }
  final last = code.substring(code.length - 1);
  final isBedLetter = RegExp(r'[A-Za-z]').hasMatch(last);
  return isBedLetter
      ? (room: code.substring(0, code.length - 1), bed: last)
      : (room: code, bed: '—');
}

class ActiveStayCard extends StatelessWidget {
  const ActiveStayCard({
    super.key,
    required this.stay,
    required this.area,
    required this.onPayRent,
  });

  final Booking stay;
  final String area;
  final VoidCallback onPayRent;

  @override
  Widget build(BuildContext context) {
    final roomBed = roomAndBed(stay);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTIVE STAY',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            stay.pgName,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            '$area · Room ${roomBed.room}, Bed ${roomBed.bed}',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TODO: Replace sample rent due text with rent ledger data.
                    Text(
                      'Rent due in 5 days',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.white),
                    ),
                    Text(
                      formatInr(stay.rent),
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: onPayRent,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(112, 48),
                ),
                child: const Text('Pay rent'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
